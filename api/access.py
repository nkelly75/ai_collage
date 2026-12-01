"""Application admission at the Easy Auth ingress; decoding alone is not authentication."""

import base64
from dataclasses import dataclass
import hashlib
import json
import logging
import os
import re
from urllib.parse import urlsplit
from uuid import UUID

from ai_collage.application.projects import FlowError
from ai_collage.engine.models import OWNER_ID


HOSTED_VARIABLES = (
    "AI_COLLAGE_TENANT_ID", "AI_COLLAGE_APPROVED_IDS", "AI_COLLAGE_MANAGED_IDENTITY_CLIENT_ID",
)
TENANT_CLAIMS = {"tid", "http://schemas.microsoft.com/identity/claims/tenantid"}
OBJECT_CLAIMS = {"oid", "http://schemas.microsoft.com/identity/claims/objectidentifier"}


def configuration_error() -> FlowError:
    logging.error("Invalid application execution/authentication configuration.")
    return FlowError("configuration_error", "Application configuration is invalid; contact the operator.", 500)


def guid(value: str) -> str:
    parsed = UUID(value)
    if not parsed.int or str(parsed) != value.lower():
        raise ValueError("Invalid identity UUID.")
    return str(parsed)


@dataclass(frozen=True)
class Settings:
    mode: str
    authority: str
    origin: str
    tenant: str = ""
    approved: frozenset[str] = frozenset()
    client_id: str = ""
    account_url: str = ""
    container: str = ""
    namespace: str = ""

    @classmethod
    def configured(cls) -> "Settings":
        mode = os.environ.get("AI_COLLAGE_MODE")
        try:
            if mode not in {"Local", "Hosted"}:
                raise ValueError("Explicit execution mode required.")
            if mode == "Local":
                if (
                    os.environ.get("WEBSITE_SITE_NAME") or os.environ.get("IDENTITY_ENDPOINT")
                    or os.environ.get("WEBSITE_HOSTNAME", "").endswith(".azurewebsites.net")
                    or any(os.environ.get(name) for name in HOSTED_VARIABLES)
                ):
                    raise ValueError("Local bypass is not permitted on Azure.")
                authority = os.environ.get("AI_COLLAGE_API_AUTHORITY", "127.0.0.1:7071")
                origin = os.environ.get("AI_COLLAGE_UI_ORIGIN", "http://127.0.0.1:5173")
                for url in (f"http://{authority}", origin):
                    parsed = urlsplit(url)
                    if (
                        parsed.scheme != "http" or parsed.hostname != "127.0.0.1"
                        or parsed.port is None or not 1 <= parsed.port <= 65535
                        or url != f"http://127.0.0.1:{parsed.port}"
                    ):
                        raise ValueError("Local addresses must be loopback origins.")
                return cls(mode, authority, origin)
            authority = os.environ["AI_COLLAGE_API_AUTHORITY"]
            origin = os.environ["AI_COLLAGE_UI_ORIGIN"]
            parsed = urlsplit(origin)
            if (
                parsed.scheme != "https" or not parsed.hostname
                or parsed.port is not None or origin != f"https://{parsed.hostname}"
                or not re.fullmatch(r"[a-z0-9][a-z0-9.-]*\.azurewebsites\.net", authority)
            ):
                raise ValueError("Configure exact hosted HTTPS ingress.")
            tenant = guid(os.environ["AI_COLLAGE_TENANT_ID"])
            approved = frozenset(guid(item) for item in os.environ["AI_COLLAGE_APPROVED_IDS"].split(","))
            client_id = guid(os.environ["AI_COLLAGE_MANAGED_IDENTITY_CLIENT_ID"])
            account = os.environ["AI_COLLAGE_BLOB_ACCOUNT_URL"]
            container = os.environ["AI_COLLAGE_BLOB_CONTAINER"]
            namespace = os.environ["AI_COLLAGE_BLOB_NAMESPACE"]
            if (
                not re.fullmatch(r"https://[a-z0-9]{3,24}\.blob\.core\.windows\.net", account)
                or account == "https://stclgdevbik2twby4e2zu.blob.core.windows.net"
                or not re.fullmatch(r"[a-z0-9](?:[a-z0-9-]{1,61}[a-z0-9])", container)
                or "--" in container
                or not re.fullmatch(r"[a-z0-9](?:[a-z0-9-]{0,62}[a-z0-9])?", namespace)
                or os.environ.get("AI_COLLAGE_STORAGE_BACKEND") != "Blob"
                or any(os.environ.get(name) for name in (
                    "AI_COLLAGE_BLOB_PROOF_LEDGER", "AI_COLLAGE_BLOB_SUBSCRIPTION_ID",
                    "AI_COLLAGE_CALL_BUDGET_PATH", "AI_COLLAGE_MAX_CALLS", "AI_COLLAGE_TRIAL_PROJECT",
                ))
                or os.environ.get("AI_COLLAGE_LIVE") not in {None, "0", "1"}
            ):
                raise ValueError("Invalid hosted storage/service configuration.")
            return cls(mode, authority, origin, tenant, approved, client_id, account, container, namespace)
        except (ValueError, KeyError, TypeError):
            raise configuration_error() from None


@dataclass(frozen=True)
class Access:
    settings: Settings
    owner_id: str


def unique_object(pairs):
    result = {}
    for key, value in pairs:
        if key in result:
            raise ValueError("Duplicate principal key.")
        result[key] = value
    return result


def principal_owner(raw: str | None, settings: Settings) -> str:
    try:
        if not raw or len(raw) > 24576:
            raise ValueError("Missing or oversized principal.")
        decoded = base64.b64decode(raw, validate=True)
        if len(decoded) > 16384 or base64.b64encode(decoded).decode("ascii") != raw:
            raise ValueError("Invalid principal encoding.")
        principal = json.loads(decoded.decode("utf-8"), object_pairs_hook=unique_object,
                               parse_constant=lambda _: (_ for _ in ()).throw(ValueError("Nonfinite JSON.")))
        if (
            not isinstance(principal, dict)
            or set(principal) != {"auth_typ", "claims", "name_typ", "role_typ"}
            or principal["auth_typ"] != "aad"
            or not isinstance(principal["name_typ"], str)
            or not isinstance(principal["role_typ"], str)
            or not isinstance(principal["claims"], list) or len(principal["claims"]) > 128
        ):
            raise ValueError("Invalid principal schema.")
        tenants, objects = [], []
        for claim in principal["claims"]:
            if (
                not isinstance(claim, dict) or set(claim) != {"typ", "val"}
                or not isinstance(claim["typ"], str) or not isinstance(claim["val"], str)
            ):
                raise ValueError("Invalid claim.")
            if claim["typ"] in TENANT_CLAIMS:
                tenants.append(guid(claim["val"]))
            if claim["typ"] in OBJECT_CLAIMS:
                objects.append(guid(claim["val"]))
        if len(tenants) != 1 or len(objects) != 1:
            raise ValueError("Missing or ambiguous identity.")
        tenant, object_id = tenants[0], objects[0]
    except (ValueError, TypeError, UnicodeError, RecursionError):
        raise FlowError("authentication_required", "Sign in to continue. Saved work remains safe.", 401) from None
    if tenant != settings.tenant or object_id not in settings.approved:
        raise FlowError("access_restricted", "This application is invitation-only.", 403)
    return "u-" + hashlib.sha256(f"ai-collage-owner-v1:{tenant}:{object_id}".encode("ascii")).hexdigest()


def authorize(req) -> Access:
    settings = Settings.configured()
    if req.headers.get("Host") != settings.authority:
        raise FlowError("forbidden_host", "Request Host is not the configured API.", 403)
    owner = OWNER_ID if settings.mode == "Local" else principal_owner(
        req.headers.get("x-ms-client-principal"), settings,
    )
    expected = (req.headers.get("X-Collage-Identity"), req.params.get("session_identity"))
    if settings.mode == "Hosted" and any(value is not None and value != owner for value in expected):
        raise FlowError("authentication_required", "Account changed. Sign in again before continuing.", 401)
    if req.method not in {"GET", "HEAD", "OPTIONS"}:
        allowed = {None, settings.origin} if settings.mode == "Local" else {settings.origin}
        if req.headers.get("Origin") not in allowed:
            raise FlowError("forbidden_origin", "Request Origin is not the configured UI.", 403)
    return Access(settings, owner)
