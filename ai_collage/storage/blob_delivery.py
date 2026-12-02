"""Short-lived, exact-blob read grants; delegation keys never leave this adapter."""

from datetime import datetime, timedelta, timezone
import threading
from urllib.parse import quote, urlsplit

from azure.core.exceptions import AzureError
from azure.storage.blob import BlobSasPermissions, BlobServiceClient, UserDelegationKey, generate_blob_sas

from .contracts import StorageUnavailable


_lock = threading.Lock()
_cached: tuple[tuple[str, str], datetime, UserDelegationKey] | None = None


class BlobAssetSigner:
    def __init__(self, account_url: str, credential, client_id: str):
        self.account_url = account_url
        self.account_name = urlsplit(account_url).hostname.split(".")[0]
        self.credential = credential
        self.client_id = client_id

    def _key(self, expires: datetime):
        global _cached
        scope = (self.account_url, self.client_id)
        with _lock:
            if _cached is not None and _cached[0] == scope and _cached[1] > expires + timedelta(seconds=30):
                return _cached[2]
            now = datetime.now(timezone.utc)
            try:
                with BlobServiceClient(
                    self.account_url, credential=self.credential, retry_total=0,
                    connection_timeout=10, read_timeout=30, logging_enable=False,
                ) as service:
                    key = service.get_user_delegation_key(
                        now - timedelta(minutes=5), now + timedelta(hours=1),
                    )
                end = datetime.fromisoformat(key.signed_expiry.replace("Z", "+00:00"))
                if end <= expires + timedelta(seconds=30):
                    raise ValueError("Delegation key lifetime is insufficient.")
            except (AzureError, ValueError, TypeError, AttributeError) as exc:
                raise StorageUnavailable("Image access signing is unavailable.") from exc
            _cached = (scope, end, key)
            return key

    def sign(self, container: str, assets: dict, expires: datetime) -> dict:
        now = datetime.now(timezone.utc)
        if not now < expires <= now + timedelta(minutes=10):
            raise StorageUnavailable("Image access authorization expired.")
        if not assets:
            return {}
        key = self._key(expires)
        result = {}
        for identity, (blob, digest, content_type) in assets.items():
            try:
                token = generate_blob_sas(
                    self.account_name, container, blob, user_delegation_key=key,
                    permission=BlobSasPermissions(read=True), expiry=expires,
                    protocol="https", cache_control="no-store", content_type=content_type,
                )
            except (AzureError, ValueError, TypeError, AttributeError) as exc:
                raise StorageUnavailable("Image access signing is unavailable.") from exc
            result[identity] = {
                "identity": digest,
                "url": f"{self.account_url}/{quote(container)}/{quote(blob, safe='/')}?{token}",
                "expires_at": expires.isoformat().replace("+00:00", "Z"),
            }
        return result
