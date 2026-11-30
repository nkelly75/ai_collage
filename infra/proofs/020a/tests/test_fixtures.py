"""Offline simulated platform headers; NOT ingress authentication verification."""
import asyncio
import base64
import importlib
import json
import os
from pathlib import Path
import sys
import unittest
from unittest.mock import patch

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "functions"))
import fixtures as f

TID = "11111111-1111-1111-1111-111111111111"
OID = "22222222-2222-2222-2222-222222222222"
OTHER = "33333333-3333-3333-3333-333333333333"
ORIGIN = "https://proof.example.invalid"


def principal(claims=None, **changes):
    value = {"auth_typ": "aad", "claims": claims if claims is not None else [
        {"typ": "tid", "val": TID}, {"typ": "oid", "val": OID}],
        "name_typ": "name", "role_typ": "roles", **changes}
    return base64.b64encode(json.dumps(value).encode()).decode()


class FixtureTests(unittest.TestCase):
    def call(self, path, *, method="GET", headers=None, body=b"", query=None, sleep=None):
        return asyncio.run(f.handle(method, path,
            headers if headers is not None else {"x-ms-client-principal": principal()},
            body, query or {}, TID, [OID], ORIGIN, **({"sleep": sleep} if sleep else {})))

    def test_constant_health_no_principal(self):
        result = self.call("health", headers={})
        self.assertEqual(result.status, 200)
        self.assertEqual(json.loads(result.body), {"proof": "020a", "ready": True})

    def test_all_private_routes_reject_absent_principal(self):
        for path in ["identity", "data", "image", "download", "action", "delay", "refresh-denied"]:
            with self.subTest(path=path):
                self.assertEqual(self.call(path, headers={}).status, 401)

    def test_identity_owner_is_stable_and_minimal(self):
        first = json.loads(self.call("identity").body)
        second = json.loads(self.call("identity").body)
        self.assertEqual(first, second)
        self.assertEqual(set(first), {"tid", "oid", "owner"})
        self.assertEqual(len(first["owner"]), 24)

    def test_mapped_platform_claims(self):
        claims = [{"typ": next(x for x in f.TENANT_CLAIMS if x != "tid"), "val": TID},
                  {"typ": next(x for x in f.OBJECT_CLAIMS if x != "oid"), "val": OID}]
        self.assertEqual(self.call("identity", headers={"x-ms-client-principal": principal(claims)}).status, 200)

    def test_real_shaped_multi_role_and_group_claims_are_allowed(self):
        claims = [
            {"typ": "http://schemas.microsoft.com/identity/claims/tenantid", "val": TID},
            {"typ": "http://schemas.microsoft.com/identity/claims/objectidentifier", "val": OID},
            {"typ": "http://schemas.microsoft.com/ws/2008/06/identity/claims/role", "val": "Reader"},
            {"typ": "http://schemas.microsoft.com/ws/2008/06/identity/claims/role", "val": "Contributor"},
            {"typ": "groups", "val": OTHER},
            {"typ": "groups", "val": "44444444-4444-4444-4444-444444444444"},
        ]
        raw = principal(claims, name_typ="http://schemas.xmlsoap.org/ws/2005/05/identity/claims/name",
                        role_typ="http://schemas.microsoft.com/ws/2008/06/identity/claims/role")
        result = self.call("identity", headers={"x-ms-client-principal": raw})
        self.assertEqual(result.status, 200)
        self.assertEqual(json.loads(result.body), json.loads(self.call("identity").body))

    def test_duplicate_object_identity_is_rejected_even_with_same_value(self):
        for duplicate_type in ["oid", "http://schemas.microsoft.com/identity/claims/objectidentifier"]:
            claims = [{"typ": "tid", "val": TID}, {"typ": "oid", "val": OID},
                      {"typ": duplicate_type, "val": OID}]
            self.assertEqual(self.call("identity", headers={"x-ms-client-principal": principal(claims)}).status, 403)

    def test_wrong_tenant_or_unadmitted_admin_rejected(self):
        for tid, oid in [(OTHER, OID), (TID, OTHER)]:
            headers = {"x-ms-client-principal": principal([{"typ": "tid", "val": tid}, {"typ": "oid", "val": oid}])}
            self.assertEqual(self.call("identity", headers=headers).status, 403)

    def test_ambiguous_claim_aliases_rejected(self):
        claims = [{"typ": "tid", "val": TID}, {"typ": "oid", "val": OID},
                  {"typ": "http://schemas.microsoft.com/identity/claims/tenantid", "val": TID}]
        self.assertEqual(self.call("identity", headers={"x-ms-client-principal": principal(claims)}).status, 403)

    def test_strict_header_schema_base64_and_uniqueness(self):
        invalid = ["!", principal() + "\n", principal(auth_typ="fake"),
                   principal(claims=[]), principal(extra="field"), principal(claims=[{"typ": "tid", "val": TID}] * 2),
                   base64.b64encode(b'{"claims":[],"claims":[]}').decode(),
                   base64.b64encode(b"\xff").decode(), "x" * 24577]
        for raw in invalid:
            with self.subTest(raw=raw[:24]):
                self.assertEqual(self.call("identity", headers={"x-ms-client-principal": raw}).status, 403)

    def test_png_private_attachment_same_bytes_and_integrity(self):
        image, download = self.call("image"), self.call("download")
        self.assertEqual(image.body, download.body)
        self.assertLessEqual(len(image.body), 65536)
        self.assertTrue(image.body.startswith(b"\x89PNG"))
        self.assertEqual(download.headers["Content-Type"], "image/png")
        self.assertIn("attachment", download.headers["Content-Disposition"])

    def test_data_is_synthetic_small_no_store(self):
        result = self.call("data")
        self.assertTrue(json.loads(result.body)["synthetic"])
        self.assertLessEqual(len(result.body), 16384)
        self.assertEqual(result.headers["Cache-Control"], "no-store")

    def test_post_exact_origin_and_json(self):
        headers = {"x-ms-client-principal": principal(), "Origin": ORIGIN, "Content-Type": "application/json"}
        result = self.call("action", method="POST", headers=headers, body=b'{"operation":"acknowledge"}')
        self.assertEqual(result.status, 200)
        for origin in [None, "null", "https://foreign.invalid", ORIGIN + "/", "http://proof.example.invalid"]:
            bad = dict(headers)
            if origin is None:
                del bad["Origin"]
            else:
                bad["Origin"] = origin
            self.assertEqual(self.call("action", method="POST", headers=bad, body=b'{}').status, 403)

    def test_post_body_contract(self):
        headers = {"x-ms-client-principal": principal(), "origin": ORIGIN, "content-type": "application/json"}
        for body in [b"[]", b"NaN", b'{"operation":"acknowledge","operation":"acknowledge"}',
                     b'{"operation":"write"}', b"\xff", b'{"operation":"acknowledge","extra":1}']:
            self.assertEqual(self.call("action", method="POST", headers=headers, body=body).status, 400)
        self.assertEqual(self.call("action", method="POST", headers=headers, body=b"x" * 1025).status, 413)
        headers["content-type"] = "text/plain"
        self.assertEqual(self.call("action", method="POST", headers=headers, body=b"{}").status, 415)

    def test_query_and_method_not_supported(self):
        self.assertEqual(self.call("delay", query={"duration": "1"}).status, 400)
        self.assertEqual(self.call("data", method="POST").status, 405)
        self.assertEqual(self.call("missing").status, 404)

    def test_delay_succeeds_without_platform_worker_markers_no_real_wait(self):
        waits = []
        async def sleep(seconds):
            waits.append(seconds)
        with patch.dict(os.environ, {}, clear=True):
            result = self.call("delay", sleep=sleep)
        value = json.loads(result.body)
        self.assertEqual(waits, [60])
        self.assertEqual(result.status, 200)
        self.assertEqual(result.headers["Cache-Control"], "no-store")
        self.assertEqual(value, {"synthetic": True, "waitSeconds": 60,
                                 "owner": json.loads(self.call("identity").body)["owner"]})

    def test_refresh_denied_is_protected(self):
        result = self.call("refresh-denied")
        self.assertEqual(result.status, 403)
        self.assertEqual(result.headers["Cache-Control"], "no-store")

    def test_adapter_with_actual_installed_azure_functions(self):
        # Real SDK import/HttpRequest/HttpResponse, but headers remain SIMULATED.
        import azure.functions as func
        adapter = importlib.import_module("function_app")
        with patch.dict(os.environ, {"PROOF_TENANT_ID": TID, "PROOF_APPROVED_IDS": OID, "PROOF_ORIGIN": ORIGIN}):
            request = func.HttpRequest(method="GET", url=ORIGIN + "/api/proof/identity",
                headers={"x-ms-client-principal": principal()}, params={}, route_params={"fixture": "identity"}, body=b"")
            result = asyncio.run(adapter.proof.build().get_user_function()(request))
        self.assertEqual(result.status_code, 200)
        self.assertEqual(json.loads(result.get_body())["oid"], OID)

    def test_adapter_deadline_is_explicit_json_no_store(self):
        import azure.functions as func
        adapter = importlib.import_module("function_app")
        async def timeout(coroutine, *, timeout):
            self.assertEqual(timeout, 90)
            coroutine.close()
            raise TimeoutError
        request = func.HttpRequest(method="GET", url=ORIGIN + "/api/proof/delay",
            headers={}, params={}, route_params={"fixture": "delay"}, body=b"")
        with patch.object(adapter.asyncio, "wait_for", timeout):
            result = asyncio.run(adapter.proof.build().get_user_function()(request))
        self.assertEqual(result.status_code, 504)
        self.assertEqual(json.loads(result.get_body()), {"error": "deadline_exceeded"})
        self.assertEqual(result.headers["Cache-Control"], "no-store")


if __name__ == "__main__":
    unittest.main()
