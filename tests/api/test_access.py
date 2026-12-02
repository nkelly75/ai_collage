import asyncio
import base64
import json
from unittest.mock import MagicMock, Mock

import azure.functions as func
import pytest

import access
import function_app
import storage_config
from ai_collage.application.projects import FlowError
from ..agent.test_agent import asyncio_wakeup_pair


TENANT = "11111111-1111-4111-8111-111111111111"
MAIN = "22222222-2222-4222-8222-222222222222"
GUEST = "33333333-3333-4333-8333-333333333333"
OTHER = "44444444-4444-4444-8444-444444444444"
CLIENT = "55555555-5555-4555-8555-555555555555"
ORIGIN = "https://collage.example"
AUTHORITY = "collage.azurewebsites.net"


@pytest.fixture
def hosted(monkeypatch, tmp_path):
    for name in (*access.HOSTED_VARIABLES, *storage_config.BLOB_VARIABLES,
                 "AI_COLLAGE_MAX_CALLS", "AI_COLLAGE_CALL_BUDGET_PATH", "AI_COLLAGE_TRIAL_PROJECT"):
        monkeypatch.delenv(name, raising=False)
    values = {
        "AI_COLLAGE_MODE": "Hosted", "AI_COLLAGE_API_AUTHORITY": AUTHORITY,
        "AI_COLLAGE_UI_ORIGIN": ORIGIN, "AI_COLLAGE_TENANT_ID": TENANT,
        "AI_COLLAGE_APPROVED_IDS": f"{MAIN},{GUEST}", "AI_COLLAGE_MANAGED_IDENTITY_CLIENT_ID": CLIENT,
        "AI_COLLAGE_STORAGE_BACKEND": "Blob",
        "AI_COLLAGE_BLOB_ACCOUNT_URL": "https://collageprod.blob.core.windows.net",
        "AI_COLLAGE_BLOB_CONTAINER": "collage", "AI_COLLAGE_BLOB_NAMESPACE": "application",
        "AI_COLLAGE_DATA_DIR": str(tmp_path / "scratch"), "AI_COLLAGE_LIVE": "0",
    }
    for name, value in values.items():
        monkeypatch.setenv(name, value)
    return values


def principal(*, tenant=TENANT, object_id=MAIN, extra=()):
    return {
        "auth_typ": "aad", "name_typ": "name", "role_typ": "roles",
        "claims": [{"typ": "tid", "val": tenant}, {"typ": "oid", "val": object_id}, *extra],
    }


def encoded(value):
    return base64.b64encode(json.dumps(value).encode()).decode()


def request(method="GET", *, raw=None, params=None, **headers):
    values = {"Host": AUTHORITY, "x-ms-client-principal": encoded(principal()), **headers}
    if raw is not None:
        values["x-ms-client-principal"] = raw
    return func.HttpRequest(method, ORIGIN + "/api/projects", headers=values, body=b"", params=params,
                           route_params={"project_id": "trip", "photo_id": "1", "proposal_id": "P001",
                                         "request_id": OTHER, "action_id": OTHER})


def test_session_uses_stable_verified_identity_not_email_or_roles(hosted):
    first = function_app.session(request())
    assert first.status_code == 200 and first.headers["Cache-Control"] == "no-store"
    data = json.loads(first.get_body())
    assert data["mode"] == "Hosted" and len(data["identity"]) == 66
    renamed = function_app.session(request(raw=encoded(principal(extra=[
        {"typ": "email", "val": "new@example.com"}, {"typ": "roles", "val": "Administrator"},
        {"typ": "roles", "val": "AnotherRole"},
    ]))))
    assert json.loads(renamed.get_body()) == data
    guest = json.loads(function_app.session(request(raw=encoded(principal(object_id=GUEST)))).get_body())
    assert guest["identity"] != data["identity"]
    assert not any(value in first.get_body().decode() for value in (TENANT, MAIN, CLIENT))


@pytest.mark.parametrize("value", [
    None, [], {}, {"auth_typ": "google"}, principal(tenant="invalid"),
    principal(object_id="0" * 36), principal(extra=[{"typ": "oid", "val": MAIN}]),
    principal(extra=[{"typ": "http://schemas.microsoft.com/identity/claims/objectidentifier", "val": OTHER}]),
    principal(extra=[{"typ": "tid", "val": TENANT}]), principal(extra=[{"typ": "roles", "val": 1}]),
    principal(extra=[{"typ": "roles", "val": "a"}] * 129),
])
def test_invalid_principal_is_401_before_work(hosted, monkeypatch, value):
    factory = Mock(side_effect=AssertionError("Storage must not be constructed"))
    monkeypatch.setattr(function_app, "project_flow", factory)
    result = function_app.projects(request(raw=encoded(value)))
    assert result.status_code == 401
    factory.assert_not_called()


@pytest.mark.parametrize("raw", ["", "%%%", "a" * 24577, base64.b64encode(b'{"x":1,"x":2}').decode(),
                                   base64.b64encode(b"\xff").decode()])
def test_invalid_encoding_is_401(hosted, raw):
    assert function_app.session(request(raw=raw)).status_code == 401


@pytest.mark.parametrize("value", [principal(object_id=OTHER), principal(tenant=OTHER),
    principal(object_id=OTHER, extra=[{"typ": "roles", "val": "Global Administrator"}])])
def test_valid_but_unadmitted_identity_is_403(hosted, value):
    result = function_app.session(request(raw=encoded(value)))
    assert result.status_code == 403
    assert json.loads(result.get_body())["error"]["code"] == "access_restricted"


@pytest.mark.parametrize("endpoint", [
    function_app.projects, function_app.project, function_app.photo, function_app.conversation,
    function_app.conversation_requests, function_app.conversation_operation, function_app.conversation_generate,
    function_app.conversation_selections, function_app.conversation_selection,
    function_app.proposal_preview, function_app.proposal_thumbnail, function_app.project_assets,
])
def test_every_private_route_rejects_before_storage(hosted, monkeypatch, endpoint):
    factory = Mock(side_effect=AssertionError("Rejected identity reached storage"))
    monkeypatch.setattr(function_app, "project_flow", factory)
    monkeypatch.setattr(function_app, "conversation_flow", factory)
    result = endpoint(request(raw=encoded(principal(object_id=OTHER))))
    if asyncio.iscoroutine(result):
        result = asyncio.run(result)
    assert result.status_code == 403
    assert result.headers["Cache-Control"] == "no-store"
    factory.assert_not_called()


@pytest.mark.parametrize("method", ["POST", "PUT", "PATCH", "DELETE"])
@pytest.mark.parametrize("origin", [None, "null", "https://elsewhere.example", ORIGIN + "/"])
def test_hosted_mutations_require_exact_origin(hosted, method, origin):
    headers = {} if origin is None else {"Origin": origin}
    with pytest.raises(FlowError) as error:
        access.authorize(request(method, **headers))
    assert error.value.code == "forbidden_origin"
    assert access.authorize(request(method, Origin=ORIGIN)).owner_id.startswith("u-")


def test_expected_identity_is_only_a_guard_not_an_owner_selector(hosted):
    guest = access.authorize(request(raw=encoded(principal(object_id=GUEST)))).owner_id
    with pytest.raises(FlowError) as error:
        access.authorize(request("POST", Origin=ORIGIN, **{"X-Collage-Identity": guest}))
    assert error.value.status == 401
    assert access.authorize(request(**{"X-Owner": guest})).owner_id != guest
    with pytest.raises(FlowError) as error:
        access.authorize(request(params={"session_identity": guest}))
    assert error.value.status == 401


@pytest.mark.parametrize("name,value", [
    ("AI_COLLAGE_MODE", None), ("AI_COLLAGE_MODE", "unknown"), ("AI_COLLAGE_TENANT_ID", ""),
    ("AI_COLLAGE_APPROVED_IDS", ""), ("AI_COLLAGE_APPROVED_IDS", MAIN + ","),
    ("AI_COLLAGE_MANAGED_IDENTITY_CLIENT_ID", "not-a-guid"),
    ("AI_COLLAGE_UI_ORIGIN", "http://collage.example"), ("AI_COLLAGE_UI_ORIGIN", ORIGIN + "/path"),
    ("AI_COLLAGE_API_AUTHORITY", "arbitrary.example/path"), ("AI_COLLAGE_STORAGE_BACKEND", "Local"),
    ("AI_COLLAGE_BLOB_ACCOUNT_URL", storage_config.DEV_ACCOUNT_URL),
    ("AI_COLLAGE_BLOB_ACCOUNT_URL", "https://collageprod.blob.core.windows.net?sig=secret"),
    ("AI_COLLAGE_BLOB_NAMESPACE", "../escape"), ("AI_COLLAGE_BLOB_CONTAINER", "bad--name"),
    ("AI_COLLAGE_BLOB_PROOF_LEDGER", "ledger.jsonl"), ("AI_COLLAGE_CALL_BUDGET_PATH", "budget.json"),
])
def test_bad_configuration_is_not_an_authentication_failure(hosted, monkeypatch, name, value):
    if value is None:
        monkeypatch.delenv(name)
    else:
        monkeypatch.setenv(name, value)
    response = function_app.session(request())
    assert response.status_code == 500
    assert json.loads(response.get_body())["error"]["code"] == "configuration_error"


@pytest.mark.parametrize("name,value", [
    ("WEBSITE_SITE_NAME", "deployed-app"), ("WEBSITE_HOSTNAME", AUTHORITY),
    ("IDENTITY_ENDPOINT", "http://platform-identity"), ("AI_COLLAGE_TENANT_ID", TENANT),
])
def test_local_bypass_rejected_on_hosted_worker(monkeypatch, name, value):
    monkeypatch.setenv("AI_COLLAGE_MODE", "Local")
    monkeypatch.setenv(name, value)
    with pytest.raises(FlowError, match="configuration"):
        access.Settings.configured()


def test_hosted_factories_use_only_designated_managed_identity(hosted, monkeypatch):
    cli = Mock(side_effect=AssertionError("No developer credential"))
    credential, container = MagicMock(), MagicMock()
    monkeypatch.setattr("azure.identity.AzureCliCredential", cli)
    monkeypatch.setattr("azure.identity.ManagedIdentityCredential", credential)
    monkeypatch.setattr("azure.storage.blob.ContainerClient", container)
    context = access.authorize(request())
    with storage_config.conversation_flow(context) as flow:
        assert flow.storage.owner_id == flow.store.owner_id == context.owner_id
        assert flow.storage.prefix == f"application/users/{context.owner_id}/"
        assert flow.client.managed_identity_client_id == CLIENT
        assert not flow.settings.live
    assert credential.call_args.kwargs["client_id"] == CLIENT
    assert credential.call_args.kwargs["retry_total"] == 0
    assert container.call_args.args == (hosted["AI_COLLAGE_BLOB_ACCOUNT_URL"], "collage")
    assert container.call_args.kwargs["retry_total"] == 0
    cli.assert_not_called()


def test_allowlist_removal_rejects_existing_principal_on_next_request(hosted, monkeypatch):
    raw = encoded(principal(object_id=GUEST))
    assert function_app.session(request(raw=raw)).status_code == 200
    monkeypatch.setenv("AI_COLLAGE_APPROVED_IDS", MAIN)
    assert function_app.session(request(raw=raw)).status_code == 403
