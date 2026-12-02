"""Explicit Local/Blob factories; no Azure imports in the Local path."""

from contextlib import contextmanager
from dataclasses import dataclass
import os
from pathlib import Path
import re

from ai_collage.application.projects import FlowError, ProjectFlow, configured_store
from ai_collage.application.conversation import ConversationFlow, ConversationSettings
from request_metrics import current
from access import Access, Settings, configuration_error


DEV_ACCOUNT_URL = "https://stclgdevbik2twby4e2zu.blob.core.windows.net"
DEV_CONTAINER = "collage"
DEV_SUBSCRIPTION = "0c6a09a0-a933-49df-9b6b-b8f65440332f"
BLOB_VARIABLES = (
    "AI_COLLAGE_BLOB_ACCOUNT_URL", "AI_COLLAGE_BLOB_CONTAINER",
    "AI_COLLAGE_BLOB_SUBSCRIPTION_ID", "AI_COLLAGE_BLOB_NAMESPACE",
    "AI_COLLAGE_BLOB_PROOF_LEDGER",
)


def backend() -> str:
    value = os.environ.get("AI_COLLAGE_STORAGE_BACKEND", "Local").lower()
    if value not in {"local", "blob"}:
        raise FlowError("configuration_error", "Choose Local or Blob API storage.", 500)
    return value


@dataclass(frozen=True)
class BlobSettings:
    namespace: str
    ledger: Path | None


def blob_settings() -> BlobSettings:
    expected = {
        "AI_COLLAGE_BLOB_ACCOUNT_URL": {DEV_ACCOUNT_URL, DEV_ACCOUNT_URL + "/"},
        "AI_COLLAGE_BLOB_CONTAINER": {DEV_CONTAINER},
        "AI_COLLAGE_BLOB_SUBSCRIPTION_ID": {DEV_SUBSCRIPTION},
    }
    if any(os.environ.get(name) not in values for name, values in expected.items()):
        raise FlowError("configuration_error", "Configure the recorded development Blob target explicitly.", 500)
    namespace = os.environ.get("AI_COLLAGE_BLOB_NAMESPACE", "")
    if not re.fullmatch(r"[a-z0-9](?:[a-z0-9-]{0,62}[a-z0-9])?", namespace):
        raise FlowError("configuration_error", "Supply a valid isolated Blob namespace.", 500)
    ConversationSettings.configured()
    value = os.environ.get("AI_COLLAGE_BLOB_PROOF_LEDGER")
    ledger = None if value is None else Path(value)
    if ledger is not None and (
        not value or not ledger.is_absolute() or not ledger.is_file()
        or not namespace.startswith("proof-019c-")
    ):
        raise FlowError("configuration_error", "Invalid opt-in Blob proof ledger.", 500)
    if ledger is not None:
        from blob_proof import ProofLimits, limits_path
        from ai_collage.engine.projects import read_json
        from ai_collage.engine.models import CollageError
        from pydantic import ValidationError

        try:
            limits = ProofLimits.model_validate(read_json(limits_path(ledger)))
        except (CollageError, ValidationError, OSError) as exc:
            raise FlowError("configuration_error", "Proof ledger requires explicit bounded limits.", 500) from exc
        if limits.namespace != namespace:
            raise FlowError("configuration_error", "Proof ledger namespace does not match.", 500)
    return BlobSettings(namespace, ledger)


@contextmanager
def project_flow(access: Access | None = None):
    if access is None:
        settings = Settings.configured()
        if settings.mode != "Local":
            raise configuration_error()
        access = Access(settings, "local-dev")
    hosted = access.settings.mode == "Hosted"
    store = configured_store(access.owner_id)
    if backend() == "local":
        if hosted:
            raise configuration_error()
        yield ProjectFlow(store)
        return
    settings = BlobSettings(access.settings.namespace, None) if hosted else blob_settings()
    from azure.identity import AzureCliCredential, ManagedIdentityCredential
    from azure.storage.blob import ContainerClient
    from ai_collage.storage.blob import BlobAssetSigner, BlobProjectStorage

    options = {}
    if settings.ledger is not None:
        from blob_proof import ProofTransport
        options["transport"] = ProofTransport(settings.ledger)
    metrics = current()
    if metrics is not None:
        from azure.core.pipeline.transport import RequestsTransport
        from blob_metrics import MetricsTransport

        transport = options.get("transport")
        # A supplied transport must retain the Blob SDK's 256 KiB read blocks.
        options["transport"] = MetricsTransport(
            transport if transport is not None else RequestsTransport(
                connection_timeout=10, read_timeout=30, connection_data_block_size=256 * 1024,
            ),
            metrics,
        )
    credential = (
        ManagedIdentityCredential(client_id=access.settings.client_id, retry_total=0,
                                  connection_timeout=10, read_timeout=30)
        if hosted else AzureCliCredential(subscription=DEV_SUBSCRIPTION, process_timeout=10)
    )
    with credential:
        with ContainerClient(
            access.settings.account_url if hosted else DEV_ACCOUNT_URL,
            access.settings.container if hosted else DEV_CONTAINER,
            credential=credential, retry_total=0,
            connection_timeout=10, read_timeout=30, **options,
        ) as container:
            if metrics is None:
                storage = BlobProjectStorage(container, settings.namespace, access.owner_id)
            else:
                from blob_metrics import MeasuredBlobProjectStorage

                storage = MeasuredBlobProjectStorage(container, settings.namespace, metrics, access.owner_id)
            if hosted:
                storage.asset_signer = BlobAssetSigner(
                    access.settings.account_url, credential, access.settings.client_id,
                )
            with storage.read_scope():
                yield ProjectFlow(store, storage)


@contextmanager
def conversation_flow(access: Access | None = None):
    from ai_collage.agent.provider import FoundryModel

    with project_flow(access) as projects:
        client = (
            FoundryModel(managed_identity_client_id=access.settings.client_id)
            if access is not None and access.settings.mode == "Hosted" else None
        )
        yield ConversationFlow(projects.store, client=client, storage=projects.storage)
