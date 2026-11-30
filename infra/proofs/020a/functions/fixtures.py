"""Synthetic proof only. Header decoding is NOT authentication.

Only the Azure ingress + Easy Auth boundary can establish header provenance.
Offline callers/tests simulate that already-verified platform header.
"""
import asyncio
import base64
import hashlib
import json
import os
import uuid
from dataclasses import dataclass
from urllib.parse import urlsplit

PNG = base64.b64decode(
    "iVBORw0KGgoAAAANSUhEUgAAAAgAAAAICAIAAABLbSncAAAAEUlEQVR4nGNQaDiAFTEMLQkAOsZYAYJCUNYAAAAASUVORK5CYII=",
    validate=True,
)
if len(PNG) > 65536 or hashlib.sha256(PNG).hexdigest() != "5e10570e23e2314d860ec0acb162a0af16fb21cfb1177fdf7d930e1d1e32ad36":
    raise RuntimeError("Synthetic PNG integrity check failed")
TENANT_CLAIMS = {"tid", "http://schemas.microsoft.com/identity/claims/tenantid"}
OBJECT_CLAIMS = {"oid", "http://schemas.microsoft.com/identity/claims/objectidentifier"}


class Rejected(Exception):
    def __init__(self, status, code):
        self.status, self.code = status, code


def unique_object(pairs):
    result = {}
    for key, value in pairs:
        if key in result:
            raise ValueError("duplicate key")
        result[key] = value
    return result


def strict_json(raw):
    return json.loads(raw, object_pairs_hook=unique_object,
                      parse_constant=lambda _: (_ for _ in ()).throw(ValueError("nonfinite")))


def guid(value):
    if not isinstance(value, str) or str(uuid.UUID(value)) != value.lower() or uuid.UUID(value).int == 0:
        raise ValueError("invalid uuid")
    return value.lower()


def identity(headers, tenant, approved):
    raw = headers.get("x-ms-client-principal")
    if not raw:
        raise Rejected(401, "identity_required")
    try:
        if not isinstance(raw, str) or len(raw) > 24576:
            raise ValueError("header size")
        decoded = base64.b64decode(raw, validate=True)
        if base64.b64encode(decoded).decode("ascii") != raw or len(decoded) > 16384:
            raise ValueError("noncanonical base64")
        principal = strict_json(decoded.decode("utf-8"))
        if (not isinstance(principal, dict) or set(principal) != {"auth_typ", "claims", "name_typ", "role_typ"}
                or principal["auth_typ"] != "aad"
                or not isinstance(principal["name_typ"], str)
                or not isinstance(principal["role_typ"], str)
                or not isinstance(principal["claims"], list) or len(principal["claims"]) > 128):
            raise ValueError("principal schema")
        found = {"tenant": [], "object": []}
        for claim in principal["claims"]:
            if (not isinstance(claim, dict) or set(claim) != {"typ", "val"}
                    or not isinstance(claim["typ"], str) or not isinstance(claim["val"], str)):
                raise ValueError("claim schema")
            # Non-identity roles/groups are legitimately multi-valued. The two
            # identity alias families are checked for exactly one value below.
            if claim["typ"] in TENANT_CLAIMS:
                found["tenant"].append(guid(claim["val"]))
            if claim["typ"] in OBJECT_CLAIMS:
                found["object"].append(guid(claim["val"]))
        if len(found["tenant"]) != 1 or len(found["object"]) != 1:
            raise ValueError("missing/ambiguous identity")
        tid, oid = found["tenant"][0], found["object"][0]
        expected_tenant = guid(tenant)
        allowed = {guid(item) for item in approved}
    except (ValueError, TypeError, KeyError, UnicodeError):
        raise Rejected(403, "identity_invalid") from None
    if tid != expected_tenant or oid not in allowed:
        raise Rejected(403, "identity_unadmitted")
    owner = hashlib.sha256(f"020a:{tid}:{oid}".encode()).hexdigest()[:24]
    return {"tid": tid, "oid": oid, "owner": owner}


@dataclass(frozen=True)
class Response:
    status: int
    body: bytes
    headers: dict


def response(status, value, content_type="application/json", extra=None):
    body = json.dumps(value, separators=(",", ":"), allow_nan=False).encode() if content_type == "application/json" else value
    if len(body) > (65536 if content_type == "image/png" else 16384):
        raise RuntimeError("fixture output exceeds contract")
    return Response(status, body, {
        "Content-Type": content_type,
        "Cache-Control": "no-store",
        "X-Content-Type-Options": "nosniff",
        **(extra or {}),
    })


async def handle(method, path, headers, body, query, tenant, approved, origin, sleep=asyncio.sleep):
    headers = {key.lower(): value for key, value in headers.items()}
    try:
        if query:
            raise Rejected(400, "query_not_supported")
        if path == "health" and method == "GET":
            return response(200, {"proof": "020a", "ready": True})
        user = identity(headers, tenant, approved)
        if path == "refresh-denied":
            return response(403, {"error": "refresh_disabled"})
        if path == "action":
            if method != "POST":
                raise Rejected(405, "method_not_allowed")
            parsed_origin = urlsplit(origin)
            if (parsed_origin.scheme != "https" or not parsed_origin.netloc or parsed_origin.path
                    or parsed_origin.query or parsed_origin.fragment
                    or headers.get("origin") != origin):
                raise Rejected(403, "origin_rejected")
            if headers.get("content-type", "").lower() != "application/json":
                raise Rejected(415, "json_required")
            if len(body) > 1024:
                raise Rejected(413, "body_too_large")
            try:
                value = strict_json(body.decode("utf-8"))
                if not isinstance(value, dict) or value != {"operation": "acknowledge"}:
                    raise ValueError("action schema")
            except (ValueError, UnicodeError):
                raise Rejected(400, "invalid_action") from None
            return response(200, {"synthetic": True, "acknowledged": True, "owner": user["owner"]})
        if method != "GET":
            raise Rejected(405, "method_not_allowed")
        if path == "identity":
            return response(200, user)
        if path == "data":
            return response(200, {"synthetic": True, "label": "020a synthetic data; no collage projects",
                                  "owner": user["owner"], "items": ["blue square", "offline fixture"]})
        if path in {"image", "download"}:
            extra = {"Content-Disposition": 'attachment; filename="020a-synthetic.png"'} if path == "download" else {}
            return response(200, PNG, "image/png", extra)
        if path == "delay":
            await sleep(60)
            instance = os.environ.get("WEBSITE_INSTANCE_ID") or os.environ.get("HOSTNAME")
            if not instance:
                raise Rejected(503, "instance_marker_unavailable")
            marker = hashlib.sha256(f"020a-instance:{instance}".encode()).hexdigest()[:16]
            return response(200, {"synthetic": True, "waitSeconds": 60, "owner": user["owner"], "instance": marker})
        raise Rejected(404, "not_found")
    except Rejected as error:
        return response(error.status, {"error": error.code})
