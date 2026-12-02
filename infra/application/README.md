# Real application deployment

The 020c application package uses the existing API, shared Python source and
React UI. It is separate from the
[retired 020a experiment](../../planning/020a_results.md#cloud-retirement-2026-12-02) and
`..\deploy.ps1` development-storage deployment.

**Checkpoint 1 is offline preparation only.** Cloud discovery, what-if,
provisioning, directory changes, publishing and HTTP checks require the
corresponding 020c authorization. Commands below document the workflow;
they are not permission to run it. See the results for actual authorized
execution and deployed state. These tools do not issue model calls. Enabling
model dispatch is a separate, explicit 020d operation; Git writes, archive
imports and resource deletion are not included.

See the [brief](../../planning/020c-real-application-deployment.md) for scope and
[results](../../planning/020c_results.md) for evidence and accepted limitations.
020c is user-accepted and closed; this does not authorize model-enabled 020d work.
The [020d brief](../../planning/020d-hosted-model-enablement.md) defines the
separately approved enablement and user-led model testing.
The [020d results](../../planning/020d_results.md) record enabled configuration
readback with no agent inference and successful user-led main/guest workflows.
020d is complete and closed with explicit user acceptance on 2026-12-02;
live mode and existing diagnostics remain enabled/available.

## Configuration and prerequisites

All scripts default to [prod.json](prod.json), independent of the terminal
directory. `-ConfigFile <path>` selects another explicitly reviewed copy.
Unknown/missing keys, malformed IDs and out-of-scope targets fail explicitly.
Do not store secrets in this file.

| Fields | Meaning |
|---|---|
| `subscriptionId`, `tenantId` | Recorded subscription `0c6a09a0-a933-49df-9b6b-b8f65440332f`, tenant `23e8e659-3981-4606-969d-075657514eab`. Each cloud command binds the subscription and verifies the signed-in tenant; scripts do not switch defaults or sign in. |
| `mainUserId`, `guestUserIds` | Main `4e433d0a-a2f2-41b1-8790-0f420d88cf95` plus an array of existing approved guests. Currently only `61c338b8-81bf-4ccb-bc0d-027d7fb5c50b`; no invitation or new user. An empty array means main-only. Duplicate IDs or the main ID among guests are rejected. |
| `resourceGroup`, `location`, `staticLocation` | `ai-collage-prod`, East US Functions/storage, East US 2 SWA; Front Door is global. |
| `namePrefix` | `clg-nk75-prod`; determines the names below, not a random environment per run. |
| `hostStorageName`, `dataStorageName` | Separate `stclgnk75prodhost` and `stclgnk75proddata`. |
| `container`, `namespace` | Private application container `collage`, fresh owner-scoped `web-v4` namespace. Not the development account or an archive migration. |
| `publisherIpv4Cidr` | One SCM publisher IPv4 `/32`. The user confirmed `86.45.13.23/32` for the 020c preflight. Reconfirm/update if the publishing connection changes. |
| `sessionMinutes` | Normal fixed 480 minutes; temporary 30-minute testing is an explicit script argument, never a changed committed default. |
| `liveModelsEnabled` | Required boolean, mapped to `AI_COLLAGE_LIVE="1"`/`"0"` by deployment and readback. The approved 020d production target is `true`. Configuration readback establishes the flag and identity bindings, not successful inference. |
| `logRetentionDays` | Target analytics **and total** retention for materialized application/gateway tables; currently 4 days. Workspace bootstrap default remains 30 days; see monitoring below. |
| `foundryResourceId`, `foundryEndpoint`, `modelDeployment` | Existing `ai_nk_2026/nkfoundry26`, `https://nkfoundry26.openai.azure.com/openai/v1/`, `gpt-5.4-mini`. The current provider already fixes this endpoint/deployment; validation rejects divergent configuration rather than implying a configurable second provider. |
| `directory` | Initially null application object/client/enterprise-application IDs. `directory.ps1` records new non-secret IDs immediately and atomically after creation, without staging them. Later runs use and verify these IDs. |

Identifiers came from retained 020a target evidence, without cloud discovery.
The existing Foundry resource ID was composed from that recorded subscription,
group and account. Their current validity, global-name availability, regional
capacity and actual permissions are **not established offline**.

Use PowerShell 7 on Windows, an installed Bicep compiler, Azure CLI, Functions
Core Tools v4, Node/npm and the existing local web/API dependency environments.
The compiler is resolved locally (PATH or the Azure CLI Bicep directory) with
`--no-restore`; scripts do not download it. Production publishing additionally
needs the application-local official SWA CLI, pinned in
[package.json](package.json) and its lockfile. The local installation was
separately approved and verified for this checkout; see
[results](../../planning/020c_results.md). For a fresh checkout, obtain tooling
approval and install it with:

```powershell
npm --prefix .\infra\application ci --no-audit --no-fund
```

Do not install global tools or alter Python environments implicitly.
Deployment needs resource/deployment write permissions and permission to assign
the listed scoped roles, including the existing Foundry account. Directory
creation, approved-user assignment and explicitly requested organizational identity consent
need separate sufficient Entra permissions; Azure resource ownership alone
does not establish them. No script registers providers or grants the operator
a directory role. Existing provider registration and advertised SWA location
are checked during authorized preview; Flex capacity/support still needs the
real Azure validation/deployment, with no silent tier/region/scale substitution.

## Concrete resources and roles

Everything new is in `ai-collage-prod`, except the permanent Entra objects and
the explicitly scoped role assignment on the existing Foundry account.

| Resource | Name/configuration |
|---|---|
| Functions plan/app | `clg-nk75-prod-plan`, `clg-nk75-prod-api`; FC1 Linux, Python 3.12/v4, 2048 MiB, maximum 1 instance, HTTP concurrency 16 applied and read back, no always-ready instances. 020c is user-accepted with image-delivery/overflow limitations; see [020c results](../../planning/020c_results.md). |
| Managed identities | `clg-nk75-prod-host`, `clg-nk75-prod-auth`, `clg-nk75-prod-workload`. Auth is separate from service credentials. |
| Host/deployment storage | `stclgnk75prodhost`, private `deployment` container, identity-based host/deployment access. |
| Application storage | `stclgnk75proddata`, private `collage` container; owner keys partition `web-v4`. |
| Static site | `clg-nk75-prod-ui`, Standard, East US 2. |
| Gateway | `clg-nk75-prod-fd` Standard Front Door, endpoint name `clg-nk75-prod`; actual generated hostname/FDID come from deployment outputs. |
| Monitoring | `clg-nk75-prod-insights`, workspace-based Application Insights, and `clg-nk75-prod-logs`, pay-as-you-go Log Analytics in East US. Functions host telemetry and Front Door access logs only; no separate collector/ingestion service. |
| Permanent registration | `clg-nk75-prod-signin`, tenant-only, gateway callback only, assignment required; main plus configured established guests only. Dedicated auth-identity federation, no client secret. |

| Principal | Role | Exact scope |
|---|---|---|
| Host identity | Storage Blob Data Owner (`b7e6dc6d-f1e8-4753-8033-0f276bb0955b`) | Host/deployment storage account only. |
| Host identity | Monitoring Metrics Publisher (`3913510d-42f4-4e42-8a64-420c390055eb`) | Application Insights component only; the Functions host exports logs using its managed identity. |
| Workload identity | Storage Blob Data Contributor (`ba92f5b4-2d11-453d-a403-e96b0029c9fe`) | Application `collage` container only. |
| Workload identity | Cognitive Services OpenAI User (`5e0bd9bd-7b93-4f28-af87-19fc36ad61bd`) | Existing `/subscriptions/0c6a09a0-a933-49df-9b6b-b8f65440332f/resourceGroups/ai_nk_2026/providers/Microsoft.CognitiveServices/accounts/nkfoundry26` only. |
| Auth identity | No Azure data-plane role | Federation into the permanent sign-in registration only. |

Storage public endpoints remain network-reachable, but anonymous blobs and
Shared Key access are disabled; service access uses designated identities.
No browser Blob/SAS credentials, developer-credential fallback, new Foundry
resource/model deployment, private endpoint or WAF is added.
Cloud preflight checks registration of `Microsoft.Insights` and
`Microsoft.OperationalInsights` as well as the application providers; it does
not register providers itself.

## Offline commands

Run these from the repository root; scripts do not depend on that cwd:

```powershell
# Print the concrete plan and compile Bicep locally; NOT Azure what-if.
.\infra\application\deploy.ps1

# Stage Functions only, or build both real artifacts into a new ignored folder.
.\infra\application\package.ps1
$package = .\infra\application\publish.ps1
```

`.artifacts\build-<id>` contains `functions` and a production Hosted `static`
bundle. Existing destinations are not deleted or reused. The Functions package
has `function_app.py` and `host.json` at its root, the shared
engine/agent/application/storage packages, prompt Markdown and layout field
guide. It excludes tests/proofs, CLI/evaluation tooling, photos, local settings,
Git data and virtual environments.

`package.ps1` recursively resolves `api\requirements.txt` ->
`requirements-agent.txt` -> root `requirements.txt` into one generated staged
requirements file. Escaping/cyclic or unsupported includes fail; there is no
second hand-maintained dependency list. Standard Core Tools remote Linux build
installs these requirements during later publishing. A local staged import
check is not evidence that that remote installation has succeeded.

## Authorized bootstrap, publish and readback

After checkpoint-1 review, obtain cloud discovery/preview approval first.
Confirm the configuration and publisher `/32`; sign in separately if needed.
Then run:

```powershell
.\infra\application\deploy.ps1 -Cloud
```

This performs target/provider/existing-model metadata reads and actual Azure
what-if, but no apply. Review the real changes before authorization to apply.
Under that subsequent authorization:

```powershell
# Closed bootstrap: no application-origin allow rule while directory IDs are null.
.\infra\application\deploy.ps1 -Cloud -Apply
.\infra\application\readback.ps1 -Cloud -Bootstrap

# Permanent directory objects/federation/assignments; IDs recorded immediately.
.\infra\application\directory.ps1 -Cloud

# Final preview: check against the approved auth/ingress scope before applying.
.\infra\application\deploy.ps1 -Cloud -Configure
.\infra\application\deploy.ps1 -Cloud -Configure -Apply
.\infra\application\readback.ps1 -Cloud

# Use the explicit reviewed path returned by the offline build.
.\infra\application\publish.ps1 -Cloud -PackageDirectory $package
.\infra\application\readback.ps1 -Cloud
.\infra\application\verify.ps1 -Cloud
```

Each apply previews first and uses PowerShell confirmation. Approval can cover
the normal checkpoint-2 bootstrap, directory, final-configuration and
publication sequence together, without repeated routine check-ins. Unexpected
preview changes, scope/permission/capacity needs and human authentication
remain stops; preview-only approval does not authorize that sequence. `-Configure`
requires recorded directory IDs; normal deployment also automatically selects
configured ingress once those IDs exist. Do not clear IDs to repeat bootstrap.

### HTTP-concurrency policy and accepted limitations

The bounded 020c trial is complete: three initial loads at 4 succeeded, the
single control at 1 reproduced the failure, and the final restored-4 load
succeeded. Its historical protocol and evidence are retained in
[020c results](../../planning/020c_results.md); this is not permission to repeat it.

**Azure now uses 16 requests per instance with maximum one instance**, matching
Bicep, the deployment summary and normal readback. The user explicitly
authorized the 4-to-16 change and accepted 020c closure with limitations.
Protected before/after fingerprints and configuration readback preserve
2048 MiB, no always-ready instances, model-disabled execution, identities,
deployment, authentication/session policy, application settings and ingress.
The narrow update used the supported Azure CLI `functionapp scale config set`
with `--trigger-type http --trigger-settings perInstanceConcurrency=16`;
no package publication or Python execution-policy change was needed.

The six-photo observation at 4 returned four prompt images, one delayed 200
and one 60-second 503. Sixteen provides headroom, not proof overflow queueing
is sound or six-photo/history/model-enabled capacity has passed. No new
application probes or load campaign accompanied the final rollout. Image
delays/failures were accepted temporary limitations. Direct-to-storage delivery
with short-lived SAS is implemented separately in 020e after model enablement;
its practical behavior is now user-accepted, including idle-expiry renewal and
guest-browser use; see [020e results](../../planning/020e_results.md).
That concurrency change introduced no UI queuing, automatic retry or timeout behavior.

### Direct Blob image policy

The 020e delivery template adds only account-scoped **Storage Blob Delegator**
for the existing workload identity and Blob CORS for the exact gateway UI origin:
GET/HEAD, no custom request headers, exposed Content-Type/Content-Length/
x-ms-request-id and a 600-second preflight cache. Existing container-scoped
data access, keyless/private storage and capacity remain unchanged.

```powershell
.\infra\application\delivery.ps1                  # Offline compile
.\infra\application\delivery.ps1 -Cloud           # Focused what-if
.\infra\application\delivery.ps1 -Cloud -Apply    # Separately authorized apply
.\infra\application\readback.ps1 -Cloud
```

Do not run a full infrastructure apply to publish this policy. The normal
offline publisher sets `VITE_BLOB_ORIGIN` from the data account; Web publication
adds only that origin to CSP `img-src`/`connect-src`. Functions and Web must be
published together for the transient descriptor contract. Readback checks exact
CORS and the dedicated role inventory in addition to existing safeguards.
Keep preceding reviewed packages and pre-change CORS/role state for rollback;
restore policy and packages together, without changing photos, sessions or models.

Normal `readback.ps1 -Cloud` expects concurrency 16. The earlier values 1 and 4
remain available only as explicit **read-only expectations** for historical/
control inspection; they do not reopen the trial or authorize a rollback.
No expectation override changes Azure or the declaration.

### Model enablement and disabling again

`liveModelsEnabled` in `prod.json` is the persistent desired state. Bicep,
deployment messages, readback and admission-update guards use it; later
deployment must not silently force models off. A conversation snapshot exposes
the effective runtime state as `live_enabled`, which the existing UI uses to
enable Send. No frontend rebuild is required for this flag.

After explicit authorization, edit that boolean to the desired state and use
the supported setting-only update below. Setting it to **false** uses the
same path to disable new model dispatch; it does not cancel already dispatched
inference or establish the outcome of an in-progress operation.

```powershell
. .\infra\application\Common.ps1
$config = Read-AppConfig .\infra\application\prod.json
Assert-CloudTarget $config
$outputs = Get-AppDeployment $config
$live = if ($config.liveModelsEnabled) { '1' } else { '0' }

# Read only the current flag; never print the full application-settings response.
$settings = Invoke-AppRest $config POST "https://management.azure.com$($outputs.appId)/config/appsettings/list?api-version=2022-03-01" -Sensitive
Write-Host "Current AI_COLLAGE_LIVE=$($settings.properties.AI_COLLAGE_LIVE); desired=$live"

# Only after reviewing/authorizing that transition. Suppress settings output.
$null = Invoke-AppAz $config @('functionapp','config','appsettings','set',
    '--resource-group',$config.resourceGroup,'--name',"$($config.namePrefix)-api",
    '--settings',"AI_COLLAGE_LIVE=$live") -Sensitive
.\infra\application\readback.ps1 -Cloud
```

Serialize operator settings updates. Capture protected configuration and
other-setting fingerprints before/after an actual transition; the CLI merges
this setting, but a concurrent update or unexpected difference must be surfaced,
not silently accepted. If the command fails or times out, inspect the current
flag and configuration before deciding whether another write is needed.
Application-setting changes may recycle the worker; no full infrastructure
deployment or application publication is required. Preserve capacity,
authentication/session policy, ingress, identities, storage and diagnostics.

Autopilot makes **zero inference calls** during 020d enablement. The user tests
initial generation/refinement, history, PNG download and reopen under main and
existing guest accounts, then gives sign-off. Leave enabled after successful
readback unless the user directs otherwise. Do not treat role/setting readback
as a live-model test or add a new call-budget ledger, queue or retry policy.

Partial bootstrap remains network-closed. Final ingress requires both the
Front Door backend service tag and exact FDID, with Easy Auth enforcing
authentication. Separate SCM ingress permits only the publisher `/32`;
SCM/FTP basic authentication stays off.

### Adding one existing guest (021)

[onboard-guest.ps1](onboard-guest.ps1) is the narrow add-one-user path for
[021 onboarding](../../planning/021-emma-onboarding.md), including individually
approved friends later. It requires PowerShell **7.4+**, the existing Azure CLI
and sufficient Graph app-assignment/user-read and ARM auth/settings permissions.
It does not sign in, invite users, grant operator roles or run the broader
`directory.ps1` reconciliation. This preparation is not authorization to run
its cloud modes.

Confirm the invitation/account separately. Use the existing enabled non-admin
**Guest object ID in this tenant**, not an email address or home-account ID.
No prior manual edit to `guestUserIds` is necessary.

```powershell
$guestObjectId = '<confirmed-guest-object-id>'

# Offline plan only; reads local config, changes nothing.
.\infra\application\onboard-guest.ps1 -GuestUserId $guestObjectId

# After cloud-read approval: inspect guest, assignment and current allowlists.
.\infra\application\onboard-guest.ps1 -GuestUserId $guestObjectId -Cloud

# After review/apply approval: one confirmation, then add access and read it back.
.\infra\application\onboard-guest.ps1 -GuestUserId $guestObjectId -Cloud -Apply
```

Apply adds only a missing default enterprise-app assignment and the guest ID to
Easy Auth/backend admission, retaining all other configured users and settings.
It saves the ID into the selected config **after** successful readback, without
staging it. `-WhatIf` with `-Cloud -Apply` reads/previews but does not apply or
save. Default mode never calls Azure; `-Cloud` without `-Apply` is read-only
(the ARM app-settings read uses a POST `/list` operation).

Backend settings changes may recycle the worker; no code publication is needed.
Existing registration, consent, eight-hour sessions, capacity, service identities
and data roles are not changed. Unexpected identities/policy drift stop rather
than silently repairing unrelated access. Already-complete reruns make no live
writes. Changes are not a cross-service transaction: on failure, inspect all
three admission layers and config before explicitly rerunning; there is no
automatic rollback/retry. Do not edit access/config concurrently.

The [tester guide](../../docs/getting-started.md) is the editable source for the
email-friendly PDF. Regenerate locally with installed Edge and PowerShell 7:

```powershell
.\docs\export-guide.ps1
```

Output: `docs\.artifacts\Collage-studio-getting-started.pdf` (ignored). Export uses
local Markdown/inline styling, an isolated disposable browser profile and a
blocked-network proxy; no site sign-in, model call or package installation.
Review the draft before sending it.

### Sign-in consent versus user admission

The approved production consent policy is **one organizational consent grant
for this application**, limited to `openid profile email`. In Graph this is an
`oauth2PermissionGrant` for the production enterprise application, the Microsoft
identity/Graph resource, `consentType: AllPrincipals`, `principalId: null` and
exactly those three scopes. It authorizes sign-in identity claims, not mailbox,
file or other downstream Graph data access. It changes neither tenant-wide
user-consent policy nor the application's single-tenant registration.

**Consent is not admission.** The enterprise application still requires user
assignment. Easy Auth's approved identity list and the backend's approved-user
list remain independently enforced. The first guest was already admitted at
all three layers; missing production-app consent caused its admin-approval
screen. The [020d results](../../planning/020d_results.md) record the subsequent
authorized consent operation and its actual readback.

Future guests such as Emma still need the authorized invitation/redemption,
enterprise-app assignment and platform/backend approved-user configuration.
They should not need a separate application consent grant for the same scopes
while this organizational grant remains in force. New scopes, revocation or a
different application require fresh review; do not broaden permissions merely
to suppress a sign-in prompt.

`directory.ps1 -Cloud -GrantIdentityConsent` now explicitly provisions/verifies
this organizational identity consent during directory reconciliation, only
under corresponding authorization. It preserves existing approved-user
personal grants, rejects unexpected resources/scopes/principals, and does not
repeat a matching organizational consent write. Without the switch it does not
grant consent. This is a directory reconciliation command, **not an isolated
consent-only update**: it also manages the documented registration/trust and
assignments. The existing production consent rollout instead used only one
Graph grant creation with protected before/after checks, not a reconciliation
or application redeployment. Ordinary browser sign-in/testing stays human-led.

Functions publication uses Core Tools `--python --build remote` and leaves
runtime/app settings to Bicep. It requires the existing `python.exe` on PATH
and temporarily passes that exact executable through Core Tools' supported
`languageWorkers:python:defaultExecutablePath` override, restoring the prior
process value afterward. This avoids its concurrent Windows Store alias
version probes; it neither changes Python environments nor uploads one.
SWA publication uses the pinned official CLI
from outside the artifact directory. Its deployment token is fetched only at
publish time, passed through a restored process environment, never printed or
stored in a keychain. Generated static configuration restricts direct SWA
ingress and keeps SPA fallback away from API/auth and missing assets.
`-Target Functions` or `-Target Web` can repair only the reviewed failed
publication; first inspect partial state rather than replaying both blindly.

Core Tools 4.17.0 can finish a successful remote build/upload/indexing and
then exit nonzero because its final **direct-origin** health check receives
403 from the intended ingress restrictions. This is not permission to ignore
publication errors: inspect the deployment pipeline result, actual indexed
Functions and configuration first. Only after confirming that specific
outcome, continue Web-only publication and verify through the gateway.
Do not open the Functions origin, enable basic authentication or replay a
completed Functions deployment merely to satisfy that probe.

`readback.ps1` checks effective runtime/capacity, settings/live-disabled mode,
identity bindings/role inventory, keyless storage, publishing/ingress,
registration/federation, monitoring bindings/scrubbing and fixed session policy. `verify.ps1` performs bounded,
cookie-free GETs for the public application shell, anonymous/spoofed gateway
API denial, forged-header direct Functions denial, direct SWA denial and a
missing asset's real 404. Neither script establishes authenticated ownership,
remote package imports, observed expiry or user acceptance.

The proof repeatedly observed platform HTML 503s lasting about 60 seconds,
sometimes after an earlier successful check. Their root cause is unresolved;
do not label them confirmed cold starts or confuse them with the repaired
delay-fixture JSON 503. Allow readiness/propagation time after publishing or
configuration changes. The read-only verifier permits up to 120 seconds per
request and reports an unexpected response explicitly, without automatic retry.
For an authorized readiness recheck, retain the first status/content type and
elapsed time, wait 10 then 20 seconds between at most two safe-read rechecks,
and stop if still failing. This is not a guaranteed 60-second readiness bound
or permission to replay sign-in, project creation, publication or model work.
See the retained [503 observations](../../planning/020a_results.md#repeated-503-observations-and-handling).

Initial Front Door activation can also return its platform 404 page before
the application route becomes usable. Resource provisioning/health and edge
readiness are different: inspect the actual route/rule state and retain the
HTTP status, elapsed time and `x-azure-ref`. Make a bounded observation rather
than repeatedly redeploying or weakening origin restrictions. A root 404 is
still a failed readiness check, not an accepted application response; require
the real built shell and rerun the boundary verifier once it becomes ready.

## Coherent logs and short retention

The application emits compact, single-line JSON through standard Python logging,
not a JSON-file ingestion pipeline or a new Python exporter. Functions keeps
its own handlers and sends each message to workspace-based Application Insights.
`APPLICATIONINSIGHTS_CONNECTION_STRING` identifies the component;
`APPLICATIONINSIGHTS_AUTHENTICATION_STRING` selects the host managed identity.
Local authentication is disabled on both monitoring resources.

Application events contain safe route categories, generated correlation IDs,
status/size/duration, and bounded error classes/stack-frame metadata. They omit
exception messages, source lines, full paths, user/project IDs, prompts, photos,
headers, cookies, tokens and bodies. Exceptions are JSON fields, never appended
multiline tracebacks. Conversation/Blob operational errors use the same helper;
lease threads inherit only log correlation, not storage transaction contexts.
`X-Collage-Request-Id` matches entry, stage, error and completion events.
`worker_id` is an opaque random ID for one imported Python process, not an
Azure instance/account identifier.

**Application JSON is in `AppTraces.Message`**, inside Azure's normal telemetry
envelope; it is not automatically expanded into custom workspace columns.
For example:

```kusto
AppTraces
| where TimeGenerated > ago(1h)
| extend event = parse_json(Message)
| where toint(event.log_version) == 1
| project TimeGenerated, Event=tostring(event.event),
    RequestId=tostring(event.request_id), Route=tostring(event.route),
    WorkerId=tostring(event.worker_id), Stage=tostring(event.stage),
    Outcome=tostring(event.outcome), StageMs=todouble(event.elapsed_ms),
    Status=toint(event.status), HandlerMs=todouble(event.handler_ms),
    ErrorType=tostring(event.error_type), Causes=event.causes
| order by TimeGenerated desc
```

Functions' standard request/platform records remain Azure telemetry, not this
JSON schema. Host configuration retains request results and application events,
disables dependency/performance-counter/live-metrics and extended HTTP collection,
and does not sample the retained low-volume events. SDK HTTP chatter is suppressed.
Front Door sends only `FrontDoorAccessLog` to `AzureDiagnostics`, with client-IP
and entire request-URI scrubbing enabled; no WAF/health logs or metrics diagnostic
stream. Verify effective scrubbing and actual records during deployment.
These logs help distinguish gateway failures from application failures; they
neither prevent platform 503s nor guarantee an application event when Python
was never reached. Local opt-in JSONL request metrics remain separate.

For initial-load failures, capture the browser report using the
[web diagnostics guide](../../web/README.md#built-in-load-diagnostics).
It documents the normally hidden controls, URL opt-in and capture lifecycle.
Browser collection and Python diagnostics remain available after 020d.

Correlate the narrow UTC window with `AppTraces` and Front Door records.
For fetches, match `X-Collage-Request-Id`/`X-Azure-Ref` when present. Native image
events do not expose response headers, so use timing/route categories and
native invocation `OperationId` rather than claiming exact per-image correlation
from scrubbed gateway paths. No `request_started` points toward a pre-entry
failure or missing telemetry, not proof of which Azure component failed.
An entry with an unfinished stage narrows where Python was waiting; a completed
request with 503 plus `request_failed` identifies an application-produced error.
An eventual 200 completion after the client failed instead shows the two sides
disagreed about completion. Stage `ok` means the wrapped call returned normally,
not that the surrounding request necessarily returned HTTP 200.
Retain safe evidence promptly within the short retention window.

The workspace bootstraps at Azure's **30-day workspace default**. The intended
short retention is a **4-day table override**, setting both analytics and total
retention so data is not deliberately retained in a longer archive. Tables
must first exist: `AzureDiagnostics` is created only after service ingestion
and cannot be precreated through the tables API. After publishing and an
authorized signed-in request, confirm real ingestion, then under explicit
cloud/change authorization run:

```powershell
.\infra\application\retention.ps1 -Cloud -Apply
.\infra\application\retention.ps1 -Cloud
```

This narrow script checks required application/gateway tables, updates only
present allowlisted telemetry tables, and reads back both retention values.
Missing tables or unsupported settings fail explicitly; there is no silent
longer-retention fallback, table creation, purge or retry. Recheck if new
telemetry tables appear. Deployment acceptance must verify JSON parsing,
ingestion/authentication, scrubbing and effective table retention, not just
Bicep/settings. Four days does not reduce ingestion charges or guarantee
instant physical deletion: Azure documents a 30-day grace when shortening
existing total retention. No tight ingestion cap is introduced.
See [table retention](https://learn.microsoft.com/en-us/azure/azure-monitor/logs/data-retention-configure)
and [AzureDiagnostics creation](https://learn.microsoft.com/en-us/azure/azure-monitor/reference/tables/azurediagnostics).

## Main/guest acceptance and separately authorized session changes

The original model-disabled checks below describe the 020c protocol; remaining
uncompleted checks were accepted as limitations at its closeout, not passes or
an automatic 020d assignment. Model-enabled 020d acceptance is user-led under
its brief. Shortened sessions, guest-removal tests and a backend restart still
require separate authorization; they are not prerequisites to model enablement.

Keep eight hours for initial basic functionality. In separate main and
established-guest browser profiles, sign in, create/list/reopen/refresh fresh
projects and verify original photos. Use distinct originals with the same
project ID to check separate owner contents; also test a main-only identifier
as guest. Check protected photo URLs directly while signed out, account switch,
private-view cleanup and model-disabled UI/API state. No chat/inference test.
After a controlled, authorized backend restart, reopen saved projects.

Follow the brief's complete boundary table. Positive preview/thumbnail/PNG
checks may need a small, separately identified deterministic operator-side
fixture using current rendering/storage contracts. No seed helper/data or
public test endpoint is shipped here; this is an explicit remaining hosted
acceptance task, not a claimed pass. Real generation/recovery stays in 020d.
Do not collect user cookies, paste console impersonation code or use archived
collages to replace these checks.

Only after satisfactory basic functionality and authorization for temporary
policy/access changes:

```powershell
# Preview; add -Apply only for the reviewed, authorized change.
.\infra\application\session.ps1 -Cloud -Minutes 30
.\infra\application\session.ps1 -Cloud -Minutes 30 -Apply
```

This deploys only the `authsettingsV2` child, not runtime/settings or packages.
Establish fresh sessions after readback and record sign-in/observation times;
test ordinary activity, canonical/encoded refresh denial and expired private
API/image access. Thirty-minute observations do not prove an observed
eight-hour lifetime. Browser cookie metadata alone is not server-side expiry.

Test guest assignment and backend admission **separately**, restoring between:

```powershell
.\infra\application\directory.ps1 -Cloud -RemoveGuestAssignment -GuestUserId 61c338b8-81bf-4ccb-bc0d-027d7fb5c50b
.\infra\application\directory.ps1 -Cloud
.\infra\application\access.ps1 -Cloud -ExcludeGuest -GuestUserId 61c338b8-81bf-4ccb-bc0d-027d7fb5c50b
.\infra\application\access.ps1 -Cloud

# Restore production even if a test fails; verify fresh main/guest sign-ins.
.\infra\application\session.ps1 -Cloud -Minutes 480 -Apply
.\infra\application\readback.ps1 -Cloud
```

Assignment removal concerns new sign-ins after propagation; old sessions may
last until original expiry. Backend allowlist removal must deny subsequent
requests once effective. The access script preserves/read-backs other settings
and never changes directory assignments. Removal requires one explicitly selected
configured guest, preserving main/other guests; normal calls restore all
configured users. Each configured guest must be an enabled, non-admin Guest.
Serialize operator changes; do not
race app-settings PUTs. An unsuccessful restoration is an unresolved blocker.

## Deadlines, capacity and recovery

Existing interpretation/generation work deadlines remain 150/210 seconds;
model stage budgets remain 120/180 seconds. `api\host.json` limits Functions
work to 225 seconds, below Front Door's configured 240-second origin timeout.
The Functions platform HTTP response ceiling remains approximately 230 seconds;
none of these settings promises unlimited synchronous execution.

The app allows six originals up to 25 MiB each, with multipart headroom in the
160 MiB Functions request-body setting. Front Door Standard's documented
unchunked request-body limit is 2 GB, not the unrelated WAF inspection limit;
no WAF is deployed. Actual maximum uploads, memory/headroom and long requests
still need hosted verification, without silently increasing limits or invoking
models. References: [Front Door limits](https://learn.microsoft.com/en-us/azure/azure-resource-manager/management/azure-subscription-service-limits#azure-front-door-standard-and-premium-tier-service-limits),
[Functions limits](https://learn.microsoft.com/en-us/azure/azure-functions/functions-scale#service-limits).

External tool waits are finite (normally 30 minutes), with no script-level
retry loop. A failed/timed-out ARM operation may have created resources.
Inspect standard subscription deployment `ai-collage-prod` and group
deployments `collage-application`, `collage-gateway`, `collage-auth` (or
`collage-session`) before a targeted repair. Preserve failed operation errors
without copying tokens or app-setting dumps into evidence.

Directory creation prints and records IDs immediately. If creation succeeded
but recording failed, recover the printed IDs and verify their tenant,
ownership marker and relationships before explicitly recording them. A matching
name is not authority to adopt an existing object; ambiguous objects/grants
stop rather than being replaced. ARM incremental deployment is not rollback
or property-level merging; normal declarations intentionally restore coherent
settings and the configured `liveModelsEnabled` state. Never substitute keys/secrets, delete data
or start a fresh RG to work around a failure. Review actual costs afterward;
scope and capacity controls are not a precise billing cap.
