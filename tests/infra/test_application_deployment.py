"""Offline application deployment checks; every Azure CLI call uses a fake."""

import json
import os
from pathlib import Path
import shutil
import subprocess
import sys

import pytest


ROOT = Path(__file__).parents[2]
APP = ROOT / "infra" / "application"
SHELL = shutil.which("pwsh.exe")
pytestmark = pytest.mark.skipif(sys.platform != "win32" or not SHELL, reason="PowerShell 7 deployment tooling")


def run_ps(command, *, cwd=ROOT, env=None, timeout=60):
    return subprocess.run(
        [SHELL, "-NoLogo", "-NoProfile", "-NonInteractive", "-Command", "$ErrorActionPreference='Stop'; " + command],
        cwd=cwd, env=env, text=True, capture_output=True, timeout=timeout,
    )


@pytest.fixture
def target(tmp_path):
    config = json.loads((APP / "prod.json").read_text())
    config["directory"] = dict.fromkeys(config["directory"])
    path = tmp_path / "prod.json"
    path.write_text(json.dumps(config))
    return config, path


@pytest.fixture
def fake_cloud(tmp_path, target):
    tools = tmp_path / "tools"
    tools.mkdir()
    state = tmp_path / "state.json"
    capture = tmp_path / "capture.jsonl"
    (tools / "az.cmd").write_text(f'@"{sys.executable}" "{tools / "az.py"}" %*\n@exit /b %errorlevel%\n')
    (tools / "az.py").write_text(
        r'''import json, os, sys
from pathlib import Path
a = sys.argv[1:]
config = json.loads(Path(os.environ["CONFIG"]).read_text())
state_path = Path(os.environ["STATE"])
s = json.loads(state_path.read_text()) if state_path.exists() else {}
with Path(os.environ["CAPTURE"]).open("a") as out: out.write(json.dumps(a) + "\n")
def finish(value):
    state_path.write_text(json.dumps(s))
    print(json.dumps(value))
    sys.exit(0)
base = f"/subscriptions/{config['subscriptionId']}/resourceGroups/{config['resourceGroup']}/providers/"
app_id = "aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa"
client_id = "bbbbbbbb-bbbb-bbbb-bbbb-bbbbbbbbbbbb"
sp_id = "cccccccc-cccc-cccc-cccc-cccccccccccc"
auth_principal = "dddddddd-dddd-dddd-dddd-dddddddddddd"
outputs = dict(appId=base+"Microsoft.Web/sites/"+config["namePrefix"]+"-api",
    appHost="application.azurewebsites.net", swaId=base+"Microsoft.Web/staticSites/"+config["namePrefix"]+"-ui",
    profileId=base+"Microsoft.Cdn/profiles/"+config["namePrefix"]+"-fd",
    authIdentityId=base+"Microsoft.ManagedIdentity/userAssignedIdentities/"+config["namePrefix"]+"-auth",
    workloadIdentityId=base+"Microsoft.ManagedIdentity/userAssignedIdentities/"+config["namePrefix"]+"-workload",
    gatewayHost="application.azurefd.net", swaHost="application.azurestaticapps.net",
    frontDoorId="eeeeeeee-eeee-eeee-eeee-eeeeeeeeeeee",
    authPrincipalId=auth_principal, dataStorageId=base+"Microsoft.Storage/storageAccounts/"+config["dataStorageName"],
    workspaceId=base+"Microsoft.OperationalInsights/workspaces/"+config["namePrefix"]+"-logs",
    insightsId=base+"Microsoft.Insights/components/"+config["namePrefix"]+"-insights")
approved = [config["mainUserId"]] + config["guestUserIds"]
host_principal="11111111-2222-3333-4444-555555555555"
workload_principal="22222222-2222-3333-4444-555555555555"
host_client="33333333-2222-3333-4444-555555555555"
workload_client="44444444-2222-3333-4444-555555555555"
auth_client="55555555-2222-3333-4444-555555555555"
host_id=base+"Microsoft.ManagedIdentity/userAssignedIdentities/"+config["namePrefix"]+"-host"
settings=dict(AI_COLLAGE_MODE="Hosted",AI_COLLAGE_API_AUTHORITY=outputs["appHost"],
    AI_COLLAGE_UI_ORIGIN="https://"+outputs["gatewayHost"],AI_COLLAGE_TENANT_ID=config["tenantId"],
    AI_COLLAGE_APPROVED_IDS=",".join(approved),
    AI_COLLAGE_MANAGED_IDENTITY_CLIENT_ID=workload_client,AI_COLLAGE_STORAGE_BACKEND="Blob",
    AI_COLLAGE_BLOB_ACCOUNT_URL=f"https://{config['dataStorageName']}.blob.core.windows.net",
    AI_COLLAGE_BLOB_CONTAINER=config["container"],AI_COLLAGE_BLOB_NAMESPACE=config["namespace"],
    AI_COLLAGE_LIVE=os.environ.get("LIVE_MODE","1" if config["liveModelsEnabled"] else "0"),
    AI_COLLAGE_DATA_DIR="/tmp/ai-collage",AzureWebJobsStorage__accountName=config["hostStorageName"],
    AzureWebJobsStorage__credential="managedidentity",AzureWebJobsStorage__clientId=host_client,
    OVERRIDE_USE_MI_FIC_ASSERTION_CLIENTID=auth_client,FUNCTIONS_REQUEST_BODY_SIZE_LIMIT="167772160",
    APPLICATIONINSIGHTS_CONNECTION_STRING="InstrumentationKey=offline;IngestionEndpoint=https://offline.invalid/",
    APPLICATIONINSIGHTS_AUTHENTICATION_STRING="Authorization=AAD;ClientId="+host_client)
if os.environ.get("BAD_SETTING"): settings[os.environ["BAD_SETTING"]]="unexpected"
if os.environ.get("EMPTY_INSIGHTS_CONNECTION"): settings["APPLICATIONINSIGHTS_CONNECTION_STRING"]=""
if a[:2] == ["provider","list"]:
    finish([dict(namespace=n,registrationState="Registered",resourceTypes=[
        dict(resourceType="staticSites",locations=["East US 2"])])
        for n in ["Microsoft.Web","Microsoft.Storage","Microsoft.ManagedIdentity","Microsoft.Cdn","Microsoft.CognitiveServices","Microsoft.Insights","Microsoft.OperationalInsights"]])
if a[:2] == ["role","assignment"]:
    principal=a[a.index("--assignee-object-id")+1]
    grants={
        host_principal:[(base+"Microsoft.Storage/storageAccounts/"+config["hostStorageName"],"b7e6dc6d-f1e8-4753-8033-0f276bb0955b"),
            (outputs["insightsId"],"3913510d-42f4-4e42-8a64-420c390055eb")],
        workload_principal:[(outputs["dataStorageId"]+"/blobServices/default/containers/"+config["container"],"ba92f5b4-2d11-453d-a403-e96b0029c9fe"),
            (outputs["dataStorageId"],"db58b8e5-c6ad-4a2a-8342-4190687cbf4a"),
            (config["foundryResourceId"],"5e0bd9bd-7b93-4f28-af87-19fc36ad61bd")],auth_principal:[]}
    finish([dict(scope=scope,roleDefinitionId="/roles/"+role) for scope,role in grants[principal]])
if a[:2] == ["account","show"]:
    finish(dict(id=config["subscriptionId"],tenantId=os.environ.get("WRONG_TENANT",config["tenantId"]),state="Enabled"))
if a[:3] == ["deployment","sub","show"]:
    finish(dict(properties=dict(provisioningState="Succeeded",outputs={k:dict(value=v) for k,v in outputs.items()})))
if a[:3] in [["deployment","sub","what-if"],["deployment","sub","create"],
    ["deployment","group","what-if"],["deployment","group","create"]]:
    if a[2]=="what-if" and "--no-pretty-print" not in a:
        print("Note: What-If uses pretty output unless explicitly disabled.")
        sys.exit(0)
    parameters=json.loads(Path(a[a.index("--parameters")+1][1:]).read_text())["parameters"]
    s.setdefault("deployments",[]).append(dict(scope=a[1],operation=a[2],parameters=parameters))
    finish(dict(properties=dict(provisioningState="Succeeded")))
if a[0] != "rest": raise AssertionError(a)
method = a[a.index("--method")+1]
url = a[a.index("--url")+1]
body = json.loads(Path(a[a.index("--body")+1][1:]).read_text()) if "--body" in a else None
if os.environ.get("FAIL_URL") and os.environ["FAIL_URL"] in url and (
    not os.environ.get("FAIL_METHOD") or method == os.environ["FAIL_METHOD"]):
    print("simulated failure",file=sys.stderr); sys.exit(9)
if url.startswith("https://management.azure.com"):
    path=url.split("https://management.azure.com")[1].split("?")[0]
    if path.endswith("/config/appsettings/list"): finish(dict(properties=s.get("settings",settings)))
    if path.endswith("/config/appsettings") and method=="PUT":
        s["settings"]=body["properties"]; finish(body)
    if path.endswith("/config/web"):
        rule=dict(action="Allow",priority=100,tag="ServiceTag",ipAddress="AzureFrontDoor.Backend",headers={"x-azure-fdid":[outputs["frontDoorId"]]})
        finish(dict(properties=dict(ipSecurityRestrictionsDefaultAction="Deny",ipSecurityRestrictions=[] if os.environ.get("BOOTSTRAP") else [rule],
            scmIpSecurityRestrictionsUseMain=False,scmIpSecurityRestrictionsDefaultAction="Deny",
            scmIpSecurityRestrictions=[dict(priority=100,action="Allow",ipAddress=config["publisherIpv4Cidr"])])))
    if path.endswith("/config/authsettingsV2"):
        if method=="PUT":
            s["auth"]=body["properties"]; finish(body)
        expiration="00:30:00" if os.environ.get("SESSION_MINUTES")=="30" else "08:00:00"
        auth=dict(platform=dict(enabled=True),globalValidation=dict(requireAuthentication=True,
            unauthenticatedClientAction="Return401",excludedPaths=[]),
            login=dict(cookieExpiration=dict(convention="FixedTime",timeToExpiration=expiration),
                allowedExternalRedirectUrls=["https://"+outputs["gatewayHost"]+"/"],
                tokenStore=dict(enabled=False,tokenRefreshExtensionHours=0)),
            httpSettings=dict(forwardProxy=dict(convention="Standard"),requireHttps=True),
            identityProviders=dict(azureActiveDirectory=dict(registration=dict(clientId=client_id,
                clientSecretSettingName="OVERRIDE_USE_MI_FIC_ASSERTION_CLIENTID",
                openIdIssuer=f"https://login.microsoftonline.com/{config['tenantId']}/v2.0"),
                validation=dict(allowedAudiences=[client_id],defaultAuthorizationPolicy=dict(allowedPrincipals=dict(identities=approved))),
                login=dict(loginParameters=["scope=openid profile email"]))))
        finish(dict(properties=s.get("auth",auth)))
    if path==outputs["appId"]:
        finish(dict(properties=dict(functionAppConfig=dict(runtime=dict(name="python",version="3.12"),
            scaleAndConcurrency=dict(instanceMemoryMB=2048,maximumInstanceCount=1,alwaysReady=[],triggers=dict(http=dict(
                perInstanceConcurrency=int(os.environ.get("HTTP_CONCURRENCY","16"))))),
            deployment=dict(storage=dict(authentication=dict(type="UserAssignedIdentity",userAssignedIdentityResourceId=host_id))))),
            identity=dict(userAssignedIdentities={k:{} for k in [host_id,outputs["authIdentityId"],outputs["workloadIdentityId"]]})))
    if path==host_id: finish(dict(properties=dict(clientId=host_client,principalId=host_principal)))
    if path==outputs["authIdentityId"]: finish(dict(properties=dict(clientId=auth_client,principalId=auth_principal)))
    if path==outputs["workloadIdentityId"]: finish(dict(properties=dict(clientId=workload_client,principalId=workload_principal)))
    if path==outputs["dataStorageId"]+"/blobServices/default":
        finish(dict(properties=dict(cors=dict(corsRules=[dict(
            allowedOrigins=["https://"+outputs["gatewayHost"]],allowedMethods=["GET","HEAD"],
            allowedHeaders=[],exposedHeaders=["Content-Type","Content-Length","x-ms-request-id"],
            maxAgeInSeconds=600)]))))
    if "/Microsoft.Storage/storageAccounts/" in path:
        finish(dict(properties=dict(allowSharedKeyAccess=False,allowBlobPublicAccess=False,supportsHttpsTrafficOnly=True,minimumTlsVersion="TLS1_2")))
    if "/basicPublishingCredentialsPolicies/" in path: finish(dict(properties=dict(allow=False)))
    if path==outputs["profileId"]: finish(dict(sku=dict(name="Standard_AzureFrontDoor"),properties=dict(originResponseTimeoutSeconds=240,
        logScrubbing=dict(state="Enabled",scrubbingRules=[dict(matchVariable=v,state="Enabled",selectorMatchOperator=os.environ.get("BAD_SCRUB_OPERATOR","EqualsAny")) for v in ["RequestIPAddress","RequestUri"]]))))
    if path==outputs["insightsId"]: finish(dict(properties=dict(WorkspaceResourceId=outputs["workspaceId"],
        DisableLocalAuth=True,DisableIpMasking=False,ConnectionString=settings["APPLICATIONINSIGHTS_CONNECTION_STRING"])))
    if path==outputs["workspaceId"]: finish(dict(properties=dict(retentionInDays=30,features=dict(disableLocalAuth=True))))
    if path.endswith("/diagnosticSettings/application-access"):
        finish(dict(properties=dict(workspaceId=outputs["workspaceId"],logs=[dict(category="FrontDoorAccessLog",enabled=True)])))
    if path.startswith(outputs["workspaceId"]+"/tables"):
        names=["AppTraces","AppRequests","AzureDiagnostics"]
        if os.environ.get("MISSING_TABLE"): names.remove(os.environ["MISSING_TABLE"])
        if path.endswith("/tables"): finish(dict(value=[dict(name=n) for n in names]))
        name=path.split("/")[-1]
        if method=="PATCH": s.setdefault("retention",{})[name]=body["properties"]; finish(body)
        finish(dict(properties=s.get("retention",{}).get(name,dict(retentionInDays=30,totalRetentionInDays=30))))
    if path==outputs["swaId"]: finish(dict(sku=dict(name="Standard"),location="eastus2"))
    if "/originGroups/" in path: finish(dict(properties={}))
    if path.endswith("/deployments/"+config["modelDeployment"]):
        finish(dict(name=config["modelDeployment"],properties=dict(provisioningState="Succeeded")))
    if path==config["foundryResourceId"]: finish(dict(id=path,name="nkfoundry26"))
    raise AssertionError((method,url,body))
if "/users/" in url:
    if "directoryRole" in url:
        finish(dict(value=[dict(id="admin")] if os.environ.get("GUEST_ADMIN") else []))
    finish(dict(id=url.split("/users/")[1].split("?")[0],
        userType=os.environ.get("GUEST_TYPE","Guest"),accountEnabled=not os.environ.get("GUEST_DISABLED")))
if "/applications?" in url: finish(dict(value=[]))
if url.endswith("/applications") and method == "POST":
    s["app"] = dict(id=app_id,appId=client_id,passwordCredentials=[],keyCredentials=[],**body)
    finish(s["app"])
if "/applications/"+app_id in url:
    if "federatedIdentityCredentials" in url:
        if method=="POST": s["fic"]=[dict(id="federation",**body)]; finish(s["fic"][0])
        finish(dict(value=s.get("fic",[])))
    if method=="PATCH": s["app"].update(body); finish(None)
    finish(s["app"])
if "/servicePrincipals?" in url:
    if "00000003-0000-0000-c000-000000000000" in url:
        finish(dict(value=[dict(id="88888888-8888-8888-8888-888888888888")]))
    finish(dict(value=[]))
if "/oauth2PermissionGrants" in url:
    if method=="POST":
        s.setdefault("consent",[]).append(dict(id=f"consent-{len(s.get('consent',[]))+1}",**body)); finish(s["consent"][-1])
    if method=="PATCH":
        grant=next(v for v in s["consent"] if v["id"]==url.split("/")[-1]); grant.update(body); finish(None)
    grants=s.get("consent",[])
    if os.environ.get("BAD_CONSENT_READBACK"):
        grants=[dict(g,scope="openid profile email User.Read") if g["consentType"]=="AllPrincipals" else g for g in grants]
    finish(dict(value=grants))
if url.endswith("/servicePrincipals") and method=="POST":
    s["sp"] = dict(id=sp_id,**body); finish(s["sp"])
if "/servicePrincipals/"+sp_id in url:
    if "appRoleAssignedTo" in url:
        if method=="POST":
            s.setdefault("assignments",[]).append(dict(id=body["principalId"],**body))
            finish(s["assignments"][-1])
        if method=="DELETE":
            s["assignments"]=[v for v in s.get("assignments",[]) if v["id"]!=url.split("/")[-1]]
            finish(None)
        finish(dict(value=s.get("assignments",[])))
    if method=="PATCH": s["sp"].update(body); finish(None)
    finish(s["sp"])
raise AssertionError((method,url,body))
''',
        encoding="utf-8",
    )
    env = os.environ.copy()
    env.update(PATH=f"{tools};{env['PATH']}", CONFIG=str(target[1]), STATE=str(state), CAPTURE=str(capture))
    return env, state, capture


def calls(capture):
    return [json.loads(line) for line in capture.read_text().splitlines()] if capture.exists() else []


@pytest.mark.parametrize("change", [
    {"unexpected": True},
    {"resourceGroup": "ai-collage-dev"},
    {"sessionMinutes": 5},
    {"sessionMinutes": "480"},
    {"liveModelsEnabled": None},
    {"liveModelsEnabled": 0},
    {"liveModelsEnabled": 1},
    {"liveModelsEnabled": "false"},
    {"liveModelsEnabled": "true"},
    {"guestUserIds": ["not-a-uuid"]},
    {"guestUserIds": "61c338b8-81bf-4ccb-bc0d-027d7fb5c50b"},
    {"guestUserIds": ["61c338b8-81bf-4ccb-bc0d-027d7fb5c50b"] * 2},
    {"guestUserIds": ["4e433d0a-a2f2-41b1-8790-0f420d88cf95"]},
    {"logRetentionDays": 3},
    {"publisherIpv4Cidr": "0.0.0.0/0"},
    {"dataStorageName": "stclgdevbik2twby4e2zu"},
    {"foundryResourceId": "/subscriptions/foreign/resourceGroups/other"},
])
def test_invalid_config_fails_before_any_cloud_call(target, fake_cloud, change):
    config, path = target
    config.update(change)
    path.write_text(json.dumps(config))
    result = run_ps(f"& '{APP / 'deploy.ps1'}' -ConfigFile '{path}' -Cloud", env=fake_cloud[0])
    assert result.returncode != 0
    assert calls(fake_cloud[2]) == []


def test_missing_live_flag_fails_before_any_cloud_call(target, fake_cloud):
    config, path = target
    del config["liveModelsEnabled"]
    path.write_text(json.dumps(config))
    result = run_ps(f"& '{APP / 'deploy.ps1'}' -ConfigFile '{path}' -Cloud", env=fake_cloud[0])
    assert result.returncode != 0
    assert calls(fake_cloud[2]) == []


@pytest.mark.parametrize("script", ["directory.ps1", "readback.ps1", "access.ps1", "verify.ps1", "retention.ps1"])
def test_cloud_scripts_require_explicit_opt_in(script, target, fake_cloud):
    result = run_ps(f"& '{APP / script}' -ConfigFile '{target[1]}'", env=fake_cloud[0])
    assert result.returncode != 0
    assert calls(fake_cloud[2]) == []


def test_wrong_tenant_prevents_directory_requests(target, fake_cloud):
    env, _, capture = fake_cloud
    env["WRONG_TENANT"] = "ffffffff-ffff-ffff-ffff-ffffffffffff"
    result = run_ps(f"& '{APP / 'directory.ps1'}' -ConfigFile '{target[1]}' -Cloud -Confirm:$false", env=env)
    assert result.returncode != 0
    assert len(calls(capture)) == 1


def test_directory_partial_failure_records_ids_and_rerun_does_not_duplicate(target, fake_cloud):
    env, state_path, capture = fake_cloud
    command = f"& '{APP / 'directory.ps1'}' -ConfigFile '{target[1]}' -Cloud -Confirm:$false"
    env["FAIL_URL"] = "federatedIdentityCredentials"
    result = run_ps(command, env=env)
    assert result.returncode != 0
    recorded = json.loads(target[1].read_text())
    assert all(recorded["directory"].values())
    assert not state_path.read_text().count('"fic"')
    env.pop("FAIL_URL")
    result = run_ps(command, env=env)
    assert result.returncode == 0, result.stderr + result.stdout
    first_state = json.loads(state_path.read_text())
    result = run_ps(command, env=env)
    assert result.returncode == 0, result.stderr + result.stdout
    assert json.loads(state_path.read_text()) == first_state
    requests = calls(capture)
    posts = [a[a.index("--url") + 1] for a in requests if "--method" in a and a[a.index("--method")+1] == "POST"]
    assert posts.count("https://graph.microsoft.com/v1.0/applications") == 1
    assert posts.count("https://graph.microsoft.com/v1.0/servicePrincipals") == 1
    assert len(first_state["assignments"]) == 2
    assert first_state["app"]["web"]["implicitGrantSettings"] == {
        "enableIdTokenIssuance": True, "enableAccessTokenIssuance": False,
    }


def test_guest_assignment_removal_and_restore_are_separate_from_admission(target, fake_cloud):
    env, state, capture = fake_cloud
    command = f"& '{APP / 'directory.ps1'}' -ConfigFile '{target[1]}' -Cloud -Confirm:$false"
    assert run_ps(command, env=env).returncode == 0
    result = run_ps(command + f" -RemoveGuestAssignment -GuestUserId '{target[0]['guestUserIds'][0]}'", env=env)
    assert result.returncode == 0, result.stderr
    assert [a["principalId"] for a in json.loads(state.read_text())["assignments"]] == [target[0]["mainUserId"]]
    assert run_ps(command, env=env).returncode == 0
    assert len(json.loads(state.read_text())["assignments"]) == 2
    assert not any("appsettings" in " ".join(call) for call in calls(capture))


def initialize_directory(target, fake_cloud):
    result = run_ps(f"& '{APP / 'directory.ps1'}' -ConfigFile '{target[1]}' -Cloud -Confirm:$false", env=fake_cloud[0])
    assert result.returncode == 0, result.stderr + result.stdout


@pytest.fixture
def onboarding_cloud(target, fake_cloud):
    initialize_directory(target, fake_cloud)
    config = json.loads(target[1].read_text())
    state = json.loads(fake_cloud[1].read_text())
    approved = [config["mainUserId"]] + config["guestUserIds"]
    state["settings"] = {
        "AI_COLLAGE_MODE": "Hosted", "AI_COLLAGE_TENANT_ID": config["tenantId"],
        "AI_COLLAGE_LIVE": "1" if config["liveModelsEnabled"] else "0",
        "AI_COLLAGE_APPROVED_IDS": ",".join(approved), "UNRELATED_SETTING": "preserve-private-value",
    }
    state["auth"] = {
        "platform": {"enabled": True},
        "globalValidation": {"requireAuthentication": True, "unauthenticatedClientAction": "Return401"},
        "login": {"cookieExpiration": {"convention": "FixedTime", "timeToExpiration": "08:00:00"},
                  "tokenStore": {"enabled": False, "tokenRefreshExtensionHours": 0}},
        "identityProviders": {"azureActiveDirectory": {
            "registration": {"clientId": config["directory"]["clientId"],
                             "openIdIssuer": f"https://login.microsoftonline.com/{config['tenantId']}/v2.0"},
            "login": {"loginParameters": ["scope=openid profile email"]},
            "validation": {"defaultAuthorizationPolicy": {"allowedPrincipals": {"identities": approved}}},
        }},
        "unrelatedPolicy": {"preserve": ["this", "too"]},
    }
    fake_cloud[1].write_text(json.dumps(state))
    fake_cloud[2].write_text("")
    return fake_cloud


def onboarding_command(target):
    return (f"& '{APP / 'onboard-guest.ps1'}' -ConfigFile '{target[1]}' "
            "-GuestUserId '99999999-9999-9999-9999-999999999999'")


def onboarding_writes(capture):
    return [(args[args.index("--method") + 1], args[args.index("--url") + 1])
            for args in calls(capture) if args[0] == "rest" and
            args[args.index("--method") + 1] != "GET" and
            "/config/appsettings/list?" not in args[args.index("--url") + 1]]


def test_onboard_offline_preview_and_whatif_do_not_write(target, onboarding_cloud):
    env, state, capture = onboarding_cloud
    before = target[1].read_bytes()
    command = onboarding_command(target)
    assert run_ps(command, env=env).returncode == 0
    assert calls(capture) == []
    for options in (" -Cloud", " -Cloud -Apply -WhatIf"):
        result = run_ps(command + options, env=env)
        assert result.returncode == 0, result.stderr + result.stdout
        assert onboarding_writes(capture) == []
        assert target[1].read_bytes() == before
    assert "preserve-private-value" not in result.stdout + result.stderr


@pytest.mark.parametrize("options", [
    "-Apply",
    "-GuestUserId 'not-an-id'",
])
def test_onboard_invalid_input_stops_before_cloud(target, onboarding_cloud, options):
    env, state, capture = onboarding_cloud
    command = (f"& '{APP / 'onboard-guest.ps1'}' -ConfigFile '{target[1]}' {options}"
               if options.startswith("-GuestUserId") else onboarding_command(target) + " " + options)
    result = run_ps(command, env=env)
    assert result.returncode != 0
    assert calls(capture) == []


@pytest.mark.parametrize("variable,value", [
    ("GUEST_TYPE", "Member"), ("GUEST_DISABLED", "1"), ("GUEST_ADMIN", "1"),
    ("WRONG_TENANT", "ffffffff-ffff-ffff-ffff-ffffffffffff"),
])
def test_onboard_rejects_wrong_identity_without_writes(target, onboarding_cloud, variable, value):
    env, state, capture = onboarding_cloud
    env[variable] = value
    before = target[1].read_bytes()
    result = run_ps(onboarding_command(target) + " -Cloud -Apply -Confirm:$false", env=env)
    assert result.returncode != 0
    assert onboarding_writes(capture) == []
    assert target[1].read_bytes() == before


@pytest.mark.parametrize("layer", ["assignments", "auth", "settings", "session"])
def test_onboard_stops_on_unexpected_existing_admission(target, onboarding_cloud, layer):
    env, state_path, capture = onboarding_cloud
    state = json.loads(state_path.read_text())
    unexpected = "77777777-7777-7777-7777-777777777777"
    if layer == "assignments":
        state[layer][0]["principalId"] = unexpected
    elif layer == "auth":
        state[layer]["identityProviders"]["azureActiveDirectory"]["validation"][
            "defaultAuthorizationPolicy"]["allowedPrincipals"]["identities"].append(unexpected)
    elif layer == "session":
        state["auth"]["login"]["cookieExpiration"]["timeToExpiration"] = "00:30:00"
    else:
        state[layer]["AI_COLLAGE_APPROVED_IDS"] += "," + unexpected
    state_path.write_text(json.dumps(state))
    before = target[1].read_bytes()
    result = run_ps(onboarding_command(target) + " -Cloud -Apply -Confirm:$false", env=env)
    assert result.returncode != 0
    assert "Unexpected" in result.stderr
    assert onboarding_writes(capture) == []
    assert target[1].read_bytes() == before


def test_onboard_adds_one_guest_preserves_policy_and_is_idempotent(target, onboarding_cloud):
    env, state_path, capture = onboarding_cloud
    before_config = json.loads(target[1].read_text())
    before = json.loads(state_path.read_text())
    command = onboarding_command(target) + " -Cloud -Apply -Confirm:$false"
    result = run_ps(command, env=env)
    assert result.returncode == 0, result.stderr + result.stdout
    after_config = json.loads(target[1].read_text())
    guest = "99999999-9999-9999-9999-999999999999"
    assert after_config == dict(before_config, guestUserIds=before_config["guestUserIds"] + [guest])
    after = json.loads(state_path.read_text())
    approved = [after_config["mainUserId"]] + after_config["guestUserIds"]
    assert [a["principalId"] for a in after["assignments"]] == approved
    assert after["settings"] == dict(before["settings"], AI_COLLAGE_APPROVED_IDS=",".join(approved))
    before["auth"]["identityProviders"]["azureActiveDirectory"]["validation"][
        "defaultAuthorizationPolicy"]["allowedPrincipals"]["identities"] = approved
    assert after["auth"] == before["auth"]
    assert after["app"] == before["app"] and after["fic"] == before["fic"]
    writes = onboarding_writes(capture)
    assert len(writes) == 3
    assert writes[0][0] == "POST" and writes[0][1].endswith("/appRoleAssignedTo")
    assert writes[1][0] == "PUT" and "/config/authsettingsV2?" in writes[1][1]
    assert writes[2][0] == "PUT" and "/config/appsettings?" in writes[2][1]
    result = run_ps(command, env=env)
    assert result.returncode == 0, result.stderr + result.stdout
    assert onboarding_writes(capture) == writes
    assert json.loads(state_path.read_text()) == after


def test_onboard_partial_failure_stops_without_retry_and_can_resume(target, onboarding_cloud):
    env, state_path, capture = onboarding_cloud
    before = target[1].read_bytes()
    env.update(FAIL_URL="/config/appsettings?", FAIL_METHOD="PUT")
    command = onboarding_command(target) + " -Cloud -Apply -Confirm:$false"
    result = run_ps(command, env=env)
    assert result.returncode != 0
    assert "Live access may be partial" in result.stderr
    assert target[1].read_bytes() == before
    assert len(onboarding_writes(capture)) == 3
    env.pop("FAIL_URL")
    env.pop("FAIL_METHOD")
    result = run_ps(command, env=env)
    assert result.returncode == 0, result.stderr + result.stdout
    writes = onboarding_writes(capture)
    assert len(writes) == 4 and writes[-1][0] == "PUT" and "/config/appsettings?" in writes[-1][1]
    assert len(json.loads(state_path.read_text())["assignments"]) == 3
    assert len(json.loads(target[1].read_text())["guestUserIds"]) == 2


@pytest.mark.parametrize("live", [False, True])
def test_readback_checks_effective_runtime_identity_and_normal_policy(target, fake_cloud, live):
    config, path = target
    config["liveModelsEnabled"] = live
    path.write_text(json.dumps(config))
    initialize_directory(target, fake_cloud)
    result = run_ps(f"& '{APP / 'readback.ps1'}' -ConfigFile '{target[1]}' -Cloud", env=fake_cloud[0])
    assert result.returncode == 0, result.stderr + result.stdout
    assert "configuration evidence" in result.stdout
    assert f"models {'enabled' if live else 'disabled'}" in result.stdout


@pytest.mark.parametrize("live", [False, True])
@pytest.mark.parametrize("script", ["readback.ps1", "access.ps1"])
def test_live_mode_mismatch_is_rejected_without_writes(target, fake_cloud, live, script):
    config, path = target
    config["liveModelsEnabled"] = live
    path.write_text(json.dumps(config))
    env, _, capture = fake_cloud
    env.update(BOOTSTRAP="1", LIVE_MODE="0" if live else "1")
    options = "-Confirm:$false" if script == "access.ps1" else "-Bootstrap"
    result = run_ps(f"& '{APP / script}' -ConfigFile '{path}' -Cloud {options}", env=env)
    assert result.returncode != 0
    assert ("execution configuration" if script == "access.ps1" else "AI_COLLAGE_LIVE") in result.stderr
    assert all(call[call.index("--method") + 1] in {"GET", "POST"}
               for call in calls(capture) if call[0] == "rest")


@pytest.mark.parametrize("actual,expected,succeeds", [
    (1, None, False),
    (1, 1, True),
    (4, None, False),
    (4, 4, True),
    (16, 4, False),
    (4, 1, False),
    (10, None, False),
])
def test_http_concurrency_control_readback_requires_an_explicit_matching_expectation(
    target, fake_cloud, actual, expected, succeeds,
):
    env, _, capture = fake_cloud
    env.update(BOOTSTRAP="1", HTTP_CONCURRENCY=str(actual))
    command = f"& '{APP / 'readback.ps1'}' -ConfigFile '{target[1]}' -Cloud -Bootstrap"
    if expected is not None:
        command += f" -ExpectedHttpConcurrency {expected}"
    result = run_ps(command, env=env)
    assert (result.returncode == 0) == succeeds, result.stderr + result.stdout
    if not succeeds:
        assert "runtime/capacity" in result.stderr
    for call in calls(capture):
        if call[:1] == ["rest"]:
            method = call[call.index("--method") + 1]
            url = call[call.index("--url") + 1]
            assert method == "GET" or (method == "POST" and "/config/appsettings/list?" in url)


def test_closed_bootstrap_readback_does_not_require_directory_configuration(target, fake_cloud):
    fake_cloud[0]["BOOTSTRAP"] = "1"
    result = run_ps(f"& '{APP / 'readback.ps1'}' -ConfigFile '{target[1]}' -Cloud -Bootstrap", env=fake_cloud[0])
    assert result.returncode == 0, result.stderr + result.stdout
    assert not any("graph.microsoft.com" in " ".join(call) for call in calls(fake_cloud[2]))


def test_batch_transport_preserves_encoded_urls_spaces_and_shell_metacharacters(target, fake_cloud):
    url = f"https://graph.microsoft.com/v1.0/users/{target[0]['mainUserId']}?tag=two%20words!&next=one two"
    command = (
        f". '{APP / 'Common.ps1'}'; $config=Read-AppConfig '{target[1]}'; "
        f"Invoke-AppRest $config GET '{url}' | Out-Null"
    )
    result = run_ps(command, env=fake_cloud[0])
    assert result.returncode == 0, result.stderr + result.stdout
    request, = calls(fake_cloud[2])
    assert request[request.index("--url") + 1] == url


def test_sensitive_command_failure_is_not_retried_or_disclosed(target, fake_cloud):
    fake_cloud[0]["FAIL_URL"] = "/users/"
    command = (
        f". '{APP / 'Common.ps1'}'; $config=Read-AppConfig '{target[1]}'; "
        f"Invoke-AppRest $config GET 'https://graph.microsoft.com/v1.0/users/{target[0]['mainUserId']}' -Sensitive"
    )
    result = run_ps(command, env=fake_cloud[0])
    assert result.returncode != 0
    assert "sensitive output suppressed" in result.stderr
    assert "simulated failure" not in result.stderr + result.stdout
    assert len(calls(fake_cloud[2])) == 1


def test_missing_publisher_tool_stops_before_cloud_or_partial_publication(tmp_path, target, fake_cloud):
    tooling = tmp_path / "application"
    tooling.mkdir()
    for name in ("publish.ps1", "Common.ps1"):
        shutil.copyfile(APP / name, tooling / name)
    package = tmp_path / "build"
    for relative in ("functions/host.json", "static/index.html"):
        path = package / relative
        path.parent.mkdir(parents=True, exist_ok=True)
        path.write_text("")
    result = run_ps(
        f"& '{tooling / 'publish.ps1'}' -ConfigFile '{target[1]}' -Cloud -Target Web "
        f"-PackageDirectory '{package}' -Confirm:$false", env=fake_cloud[0],
    )
    assert result.returncode != 0
    assert "pinned local SWA CLI" in result.stderr
    assert calls(fake_cloud[2]) == []


@pytest.mark.parametrize("fail", [False, True])
def test_functions_publisher_pins_python_and_restores_process_override(tmp_path, target, fake_cloud, fail):
    tooling = tmp_path / "application"
    tooling.mkdir()
    shutil.copyfile(APP / "publish.ps1", tooling / "publish.ps1")
    (tooling / "readback.ps1").write_text("param($ConfigFile,[switch]$Cloud)\n")
    (tooling / "Common.ps1").write_text((APP / "Common.ps1").read_text() + r'''
$originalTool = ${function:Invoke-AppTool}
function Invoke-AppTool {
    param($File,$Arguments,$WorkingDirectory,[switch]$Sensitive)
    if ($File -eq 'func.exe') {
        [Environment]::GetEnvironmentVariable('languageWorkers:python:defaultExecutablePath','Process') |
            Set-Content -LiteralPath $env:PYTHON_CAPTURE
        if ($env:FAIL_PUBLICATION -eq '1') { throw 'Simulated publication failure.' }
        return
    }
    & $originalTool @PSBoundParameters
}
''')
    tools = Path(fake_cloud[0]["PATH"].split(os.pathsep)[0])
    shutil.copyfile(sys.executable, tools / "func.exe")
    capture = tmp_path / "python.txt"
    fake_cloud[0].update(PYTHON_CAPTURE=str(capture), FAIL_PUBLICATION=str(int(fail)))
    package = tmp_path / "build"
    for relative in ("functions/host.json", "static/index.html"):
        path = package / relative
        path.parent.mkdir(parents=True, exist_ok=True)
        path.write_text("")
    command = (
        "[Environment]::SetEnvironmentVariable('languageWorkers:python:defaultExecutablePath','previous','Process'); "
        f"try {{ & '{tooling / 'publish.ps1'}' -ConfigFile '{target[1]}' -Cloud -Target Functions "
        f"-PackageDirectory '{package}' -Confirm:$false }} finally {{ "
        "Write-Output ('RESTORED=' + [Environment]::GetEnvironmentVariable("
        "'languageWorkers:python:defaultExecutablePath','Process')) }"
    )
    result = run_ps(command, env=fake_cloud[0])
    assert (result.returncode != 0) == fail, result.stderr + result.stdout
    assert Path(capture.read_text().strip()) == Path(shutil.which("python.exe", path=fake_cloud[0]["PATH"]))
    assert "RESTORED=previous" in result.stdout


@pytest.mark.parametrize("setting", ["AI_COLLAGE_MODE", "AI_COLLAGE_LIVE", "AI_COLLAGE_MANAGED_IDENTITY_CLIENT_ID", "APPLICATIONINSIGHTS_AUTHENTICATION_STRING"])
def test_readback_rejects_unsafe_effective_configuration(target, fake_cloud, setting):
    initialize_directory(target, fake_cloud)
    fake_cloud[0]["BAD_SETTING"] = setting
    result = run_ps(f"& '{APP / 'readback.ps1'}' -ConfigFile '{target[1]}' -Cloud", env=fake_cloud[0])
    assert result.returncode != 0
    assert setting in result.stderr


@pytest.mark.parametrize("variable,value,message", [
    ("EMPTY_INSIGHTS_CONNECTION", "1", "monitoring workspace/authentication"),
    ("BAD_SCRUB_OPERATOR", "Equals", "gateway log scrubbing"),
])
def test_readback_rejects_missing_telemetry_binding_or_partial_scrubbing(target, fake_cloud, variable, value, message):
    fake_cloud[0]["BOOTSTRAP"] = "1"
    fake_cloud[0][variable] = value
    result = run_ps(f"& '{APP / 'readback.ps1'}' -ConfigFile '{target[1]}' -Cloud -Bootstrap", env=fake_cloud[0])
    assert result.returncode != 0
    assert message in result.stderr


def test_session_override_only_deploys_auth_child_and_preserves_committed_default(target, fake_cloud):
    initialize_directory(target, fake_cloud)
    before = target[1].read_bytes()
    fake_cloud[0]["SESSION_MINUTES"] = "30"
    result = run_ps(f"& '{APP / 'session.ps1'}' -ConfigFile '{target[1]}' -Cloud -Apply -Minutes 30 -Confirm:$false", env=fake_cloud[0])
    assert result.returncode == 0, result.stderr + result.stdout
    deployments = json.loads(fake_cloud[1].read_text())["deployments"]
    assert [d["operation"] for d in deployments] == ["what-if", "create"]
    assert all(d["scope"] == "group" for d in deployments)
    assert deployments[-1]["parameters"]["sessionMinutes"]["value"] == 30
    assert target[1].read_bytes() == before


@pytest.mark.parametrize("live", [False, True])
def test_backend_guest_removal_preserves_other_settings_and_restores(target, fake_cloud, live):
    config, path = target
    config["liveModelsEnabled"] = live
    path.write_text(json.dumps(config))
    command = f"& '{APP / 'access.ps1'}' -ConfigFile '{target[1]}' -Cloud -Confirm:$false"
    result = run_ps(command + f" -ExcludeGuest -GuestUserId '{target[0]['guestUserIds'][0]}'", env=fake_cloud[0])
    assert result.returncode == 0, result.stderr + result.stdout
    removed = json.loads(fake_cloud[1].read_text())["settings"]
    assert removed["AI_COLLAGE_APPROVED_IDS"] == target[0]["mainUserId"]
    assert removed["AI_COLLAGE_LIVE"] == ("1" if live else "0")
    result = run_ps(command, env=fake_cloud[0])
    assert result.returncode == 0, result.stderr
    restored = json.loads(fake_cloud[1].read_text())["settings"]
    assert restored["AI_COLLAGE_APPROVED_IDS"] == ",".join([target[0]["mainUserId"]] + target[0]["guestUserIds"])
    assert {k:v for k,v in removed.items() if k != "AI_COLLAGE_APPROVED_IDS"} == {
        k:v for k,v in restored.items() if k != "AI_COLLAGE_APPROVED_IDS"}


def test_organizational_consent_preserves_personal_grant_and_is_idempotent(target, fake_cloud):
    initialize_directory(target, fake_cloud)
    state = json.loads(fake_cloud[1].read_text())
    personal = dict(id="main-consent", clientId=state["sp"]["id"], consentType="Principal",
                    principalId=target[0]["mainUserId"],
                    resourceId="88888888-8888-8888-8888-888888888888", scope=" openid profile email")
    state["consent"] = [personal]
    fake_cloud[1].write_text(json.dumps(state))
    command = f"& '{APP / 'directory.ps1'}' -ConfigFile '{target[1]}' -Cloud -GrantIdentityConsent -Confirm:$false"
    for _ in range(2):
        result = run_ps(command, env=fake_cloud[0])
        assert result.returncode == 0, result.stderr + result.stdout
    after = json.loads(fake_cloud[1].read_text())
    assert next(g for g in after["consent"] if g["consentType"] == "Principal") == personal
    assert len(after["consent"]) == 2
    organizational = next(g for g in after["consent"] if g["consentType"] == "AllPrincipals")
    assert organizational["principalId"] is None
    assert organizational["scope"] == "openid profile email"
    assert after["assignments"] == state["assignments"]
    assert after["sp"]["appRoleAssignmentRequired"] is True
    writes = [c for c in calls(fake_cloud[2]) if c[0] == "rest"
              and "/oauth2PermissionGrants" in c[c.index("--url") + 1]
              and c[c.index("--method") + 1] != "GET"]
    assert len(writes) == 1
    assert writes[0][writes[0].index("--method") + 1] == "POST"


@pytest.mark.parametrize("change", [
    {"scope": "openid profile email User.Read"},
    {"resourceId": "77777777-7777-7777-7777-777777777777"},
    {"principalId": "77777777-7777-7777-7777-777777777777"},
    {"consentType": "unexpected"},
])
def test_organizational_consent_rejects_unexpected_existing_grants(target, fake_cloud, change):
    initialize_directory(target, fake_cloud)
    state = json.loads(fake_cloud[1].read_text())
    state["consent"] = [dict(id="existing", clientId=state["sp"]["id"], consentType="AllPrincipals",
                             principalId=None, resourceId="88888888-8888-8888-8888-888888888888",
                             scope="openid profile email") | change]
    fake_cloud[1].write_text(json.dumps(state))
    result = run_ps(f"& '{APP / 'directory.ps1'}' -ConfigFile '{target[1]}' -Cloud "
                    "-GrantIdentityConsent -Confirm:$false", env=fake_cloud[0])
    assert result.returncode != 0
    assert "Unexpected consent" in result.stderr
    assert not any(c[0] == "rest" and "/oauth2PermissionGrants" in c[c.index("--url") + 1]
                   and c[c.index("--method") + 1] != "GET" for c in calls(fake_cloud[2]))


def test_organizational_consent_readback_failure_does_not_retry(target, fake_cloud):
    fake_cloud[0]["BAD_CONSENT_READBACK"] = "1"
    result = run_ps(f"& '{APP / 'directory.ps1'}' -ConfigFile '{target[1]}' -Cloud "
                    "-GrantIdentityConsent -Confirm:$false", env=fake_cloud[0])
    assert result.returncode != 0
    assert "readback differs" in result.stderr
    assert sum(c[0] == "rest" and "/oauth2PermissionGrants" in c[c.index("--url") + 1]
               and c[c.index("--method") + 1] == "POST" for c in calls(fake_cloud[2])) == 1


@pytest.mark.parametrize("guests", [[], [
    "61c338b8-81bf-4ccb-bc0d-027d7fb5c50b", "66666666-6666-6666-6666-666666666666",
]])
def test_guest_arrays_propagate_to_directory_consent_policy_and_targeted_removal(target, fake_cloud, guests):
    config, path = target
    config["guestUserIds"] = guests
    path.write_text(json.dumps(config))
    command = f"& '{APP / 'directory.ps1'}' -ConfigFile '{path}' -Cloud -Confirm:$false"
    result = run_ps(command + " -GrantIdentityConsent", env=fake_cloud[0])
    assert result.returncode == 0, result.stderr + result.stdout
    state = json.loads(fake_cloud[1].read_text())
    approved = {config["mainUserId"], *guests}
    assert {row["principalId"] for row in state["assignments"]} == approved
    assert len(state["consent"]) == 1
    assert state["consent"][0]["principalId"] is None
    assert state["consent"][0]["consentType"] == "AllPrincipals"
    assert state["consent"][0]["scope"] == "openid profile email"
    result = run_ps(f"& '{APP / 'readback.ps1'}' -ConfigFile '{path}' -Cloud", env=fake_cloud[0])
    assert result.returncode == 0, result.stderr + result.stdout
    result = run_ps(f"& '{APP / 'session.ps1'}' -ConfigFile '{path}' -Cloud", env=fake_cloud[0])
    assert result.returncode == 0, result.stderr + result.stdout
    params = json.loads(fake_cloud[1].read_text())["deployments"][-1]["parameters"]
    assert params["approvedUserIds"]["value"] == [config["mainUserId"], *guests]
    if guests:
        result = run_ps(command + f" -RemoveGuestAssignment -GuestUserId '{guests[0]}'", env=fake_cloud[0])
        assert result.returncode == 0, result.stderr + result.stdout
        state = json.loads(fake_cloud[1].read_text())
        assert {row["principalId"] for row in state["assignments"]} == approved - {guests[0]}
        access = f"& '{APP / 'access.ps1'}' -ConfigFile '{path}' -Cloud -Confirm:$false"
        result = run_ps(access + f" -ExcludeGuest -GuestUserId '{guests[0]}'", env=fake_cloud[0])
        assert result.returncode == 0, result.stderr + result.stdout
        state = json.loads(fake_cloud[1].read_text())
        assert state["settings"]["AI_COLLAGE_APPROVED_IDS"].split(",") == [config["mainUserId"], *guests[1:]]
        assert run_ps(access, env=fake_cloud[0]).returncode == 0
        assert run_ps(command, env=fake_cloud[0]).returncode == 0
        state = json.loads(fake_cloud[1].read_text())
        assert {row["principalId"] for row in state["assignments"]} == approved


@pytest.mark.parametrize("script,switch", [("directory.ps1", "RemoveGuestAssignment"), ("access.ps1", "ExcludeGuest")])
@pytest.mark.parametrize("identifier", ["", " -GuestUserId 77777777-7777-7777-7777-777777777777"])
def test_guest_removal_requires_one_explicit_configured_guest_before_cloud(target, fake_cloud, script, switch, identifier):
    result = run_ps(f"& '{APP / script}' -ConfigFile '{target[1]}' -Cloud -{switch}{identifier} -Confirm:$false", env=fake_cloud[0])
    assert result.returncode != 0
    assert calls(fake_cloud[2]) == []


def test_retention_patches_only_existing_tables_and_checks_total_not_just_analytics(target, fake_cloud):
    command = f"& '{APP / 'retention.ps1'}' -ConfigFile '{target[1]}' -Cloud"
    result = run_ps(command, env=fake_cloud[0])
    assert result.returncode != 0
    assert not any("PATCH" in call for call in calls(fake_cloud[2]))
    result = run_ps(command + " -Apply -Confirm:$false", env=fake_cloud[0])
    assert result.returncode == 0, result.stderr + result.stdout
    assert json.loads(fake_cloud[1].read_text())["retention"] == {
        name: {"retentionInDays": 4, "totalRetentionInDays": 4}
        for name in ("AppRequests", "AppTraces", "AzureDiagnostics")
    }
    result = run_ps(command, env=fake_cloud[0])
    assert result.returncode == 0, result.stderr + result.stdout


def test_retention_does_not_create_absent_azure_diagnostics_or_claim_ingestion(target, fake_cloud):
    fake_cloud[0]["MISSING_TABLE"] = "AzureDiagnostics"
    result = run_ps(f"& '{APP / 'retention.ps1'}' -ConfigFile '{target[1]}' -Cloud -Apply -Confirm:$false", env=fake_cloud[0])
    assert result.returncode != 0
    assert "not present yet" in result.stderr
    assert not any("PATCH" in call or "PUT" in call for call in calls(fake_cloud[2]))


@pytest.mark.parametrize("live", [False, True])
def test_offline_plan_and_default_cloud_preview_never_apply(target, fake_cloud, live):
    config, path = target
    config["liveModelsEnabled"] = live
    path.write_text(json.dumps(config))
    command = f"& '{APP / 'deploy.ps1'}' -ConfigFile '{target[1]}'"
    result = run_ps(command, cwd=target[1].parent, env=fake_cloud[0])
    assert result.returncode == 0, result.stderr
    assert f"Models: {'enabled' if live else 'disabled'}." in result.stdout
    assert calls(fake_cloud[2]) == []
    result = run_ps(command + " -Cloud", env=fake_cloud[0])
    assert result.returncode == 0, result.stderr + result.stdout
    deployments = json.loads(fake_cloud[1].read_text())["deployments"]
    assert [d["operation"] for d in deployments] == ["what-if"]


def test_bicep_compilation_keeps_session_update_child_only_and_bootstrap_closed(tmp_path):
    command = (
        f". '{APP / 'Common.ps1'}'; & (Get-AppCompiler) build '{APP / 'bicep' / 'main.bicep'}' "
        f"--outfile '{tmp_path / 'main.json'}' --no-restore; "
        f"& (Get-AppCompiler) build '{APP / 'bicep' / 'auth.bicep'}' --outfile '{tmp_path / 'auth.json'}' --no-restore"
    )
    result = run_ps(command)
    assert result.returncode == 0, result.stderr
    auth = json.loads((tmp_path / "auth.json").read_text())
    assert [r["type"] for r in auth["resources"]] == ["Microsoft.Web/sites/config"]
    assert "authsettingsV2" in auth["resources"][0]["name"]
    main = json.loads((tmp_path / "main.json").read_text())
    application = next(r for r in main["resources"] if r["type"] == "Microsoft.Resources/deployments" and r["name"] == "collage-application")
    site = next(r for r in application["properties"]["template"]["resources"] if r["type"] == "Microsoft.Web/sites")
    assert site["properties"]["functionAppConfig"]["scaleAndConcurrency"] == {
        "maximumInstanceCount": 1, "instanceMemoryMB": 2048, "alwaysReady": [],
        "triggers": {"http": {"perInstanceConcurrency": 16}},
    }
    assert site["properties"]["siteConfig"]["ipSecurityRestrictions"] == []
    assert site["properties"]["siteConfig"]["ipSecurityRestrictionsDefaultAction"] == "Deny"
    appsettings = next(r for r in application["properties"]["template"]["resources"]
                       if r["type"] == "Microsoft.Web/sites/config" and "'appsettings'" in r["name"])
    assert appsettings["properties"]["AI_COLLAGE_LIVE"] == "[if(parameters('config').liveModelsEnabled, '1', '0')]"


def test_package_includes_transitive_requirements_and_runtime_assets(tmp_path, fake_cloud):
    output = tmp_path / "staged functions"
    result = run_ps(f"& '{APP / 'package.ps1'}' -OutputDirectory '{output}'", cwd=tmp_path, env=fake_cloud[0])
    assert result.returncode == 0, result.stderr
    requirements = (output / "requirements.txt").read_text().splitlines()
    assert "Pillow>=11,<13" in requirements
    assert "agent-framework-openai==1.18.2" in requirements
    assert not any(line.startswith("-r") for line in requirements)
    assert (output / "function_app.py").is_file()
    assert (output / "ai_collage" / "agent" / "prompts" / "layout-agent.md").is_file()
    assert (output / "docs" / "layout-format.md").read_bytes() == (ROOT / "docs" / "layout-format.md").read_bytes()
    assert not any(p.name in {".venv", "__pycache__", "tests", "proofs", "local.settings.json", "proof_function_app.py"}
                   for p in output.rglob("*"))
    assert calls(fake_cloud[2]) == []
    sentinel = output / "user-data"
    sentinel.write_text("preserve")
    result = run_ps(f"& '{APP / 'package.ps1'}' -OutputDirectory '{output}'", env=fake_cloud[0])
    assert result.returncode != 0
    assert sentinel.read_text() == "preserve"


def test_staged_routes_and_model_instruction_assets_import_without_credentials(tmp_path):
    output = tmp_path / "functions"
    result = run_ps(f"& '{APP / 'package.ps1'}' -OutputDirectory '{output}'")
    assert result.returncode == 0, result.stderr
    python = ROOT / "api" / ".venv" / "Scripts" / "python.exe"
    if not python.is_file():
        pytest.skip("API environment is not installed")
    code = """
import socket
def blocked(*args, **kwargs): raise AssertionError("network forbidden")
socket.socket.connect = blocked
import function_app
from ai_collage.agent.provider import instruction_bundle
assert len(function_app.app.get_functions()) == 12
assert "Layout Format 3" in instruction_bundle()
"""
    env = {**os.environ, "PYTHONDONTWRITEBYTECODE": "1"}
    result = subprocess.run([str(python), "-c", code], cwd=output, env=env, capture_output=True, text=True, timeout=45)
    assert result.returncode == 0, result.stderr
