# 020c results: Real application deployment

**Current status: Complete and closed with explicit user acceptance and
limitations.** HTTP concurrency 16/one instance is applied and read back.
See the [final closeout](#020c-closeout-user-accepted-deployment-with-limitations)
for accepted limitations and uncompleted checks. Earlier sections preserve
the state and approval boundaries at each checkpoint.

## Checkpoint 1: Offline deployment package

**Implementation is prepared for checkpoint-1 review, not deployed or
user-accepted.** The user authorized implementing only the offline checkpoint
of [020c](020c-real-application-deployment.md). No Azure/Entra discovery,
what-if, provisioning, publishing, live storage, model calls or Git writes
were performed. Existing staging and accepted proof artifacts remain untouched.
Checkpoints 2 and 3, cloud costs and final phase acceptance remain outstanding.

The [operator guide](../infra/application/README.md) contains the concrete
target, resource/role inventory, prerequisites, command sequence, recovery and
proposed main/guest/session checks. [prod.json](../infra/application/prod.json)
is the single non-secret configuration; there is no approval ledger, action
dispatcher or reuse of the proof runtime helpers.

### Initial checkpoint-1 preparation

- Subscription-scoped Bicep for `ai-collage-prod`, with separate application,
  gateway, child-only auth/session and existing-Foundry inference-role modules.
  Functions start network-closed before registration; final ingress combines
  the Front Door service tag/FDID and platform authentication.
- Python 3.12 FC1 Functions at 2048 MiB, maximum one instance/concurrency one;
  SWA Standard East US 2 and global Front Door Standard. Separate keyless
  host/deployment and private application accounts, and separate host/auth/
  workload managed identities. `AI_COLLAGE_LIVE=0` throughout declarations.
- Focused deployment/preview, directory, readback, packaging/publishing,
  session, guest-admission and cookie-free HTTP verification scripts.
  Directory IDs are printed/recorded immediately; partial failures are
  resumable without name-based adoption. Session changes deploy only the
  auth child; guest assignment and backend allowlist tests are independent.
- Source staging resolves the existing requirements include chain into a
  generated deployment manifest, includes shared packages/prompts/field guide,
  and excludes Windows environments, photos, tests, proofs and local settings.
  Core Tools remote Linux dependency installation is prepared, not executed.
- Application-local official SWA CLI 2.1.0 package/lockfile. Lock generation
  used existing npm cache in offline/lockfile-only mode, without installation.
  The new CLI still requires separately approved installation before publishing.
  Narrow tooling/artifact ignore entries were added.

At this initial checkpoint, no application behavior, model budgets, layout/project contracts, accepted
proof code or Python dependency environments changed. Local CLI/web and
archived data are not repackaged as a hosted compatibility path.

### Initial offline evidence

| Check actually performed | Outcome |
|---|---|
| All infrastructure tests, including deployment-script regression | **63 passed** in 134.69 seconds; Azure CLI traffic used fake processes, not the real service. |
| Application PowerShell parsing | All nine entry-point/helper scripts parsed successfully. |
| Bicep build through default `deploy.ps1` | Successful local compilation with `--no-restore`; no Azure what-if. |
| Default `publish.ps1` | Successful production Hosted UI build and Functions source staging; no upload or dependency installation. |
| Staged imports with socket connections blocked | Real FunctionApp indexes all 12 routes; model instruction bundle reads packaged prompts and layout field guide without credentials/network. |
| Packaging boundaries | Transitive production requirements resolve; no virtualenv/local settings/photos/test/proof files; existing output directories are preserved/rejected. |
| Fake cloud/script behavior | Explicit opt-in and target checks, partial directory creation/reruns, bootstrap/final readback, sensitive failure/no replay, Windows encoded-URL argument transport, missing publisher prerequisite before cloud/partial publication, 30-minute child-only policy override, independent guest removal/restoration, preservation of other settings, preview without apply. |

Initial local build (superseded by the afterthought build linked below):
`infra\application\.artifacts\build-50b84e5748a64b588edda597b40808bf`
(`functions` and `static`). It is ignored, not a second source implementation
or a persistent approval record. Vite reports that this new external output
directory will not be emptied; no existing artifact directory was deleted.

The live HTTP verifier was parsed and its opt-in guard tested; its actual
service outcomes are deliberately unperformed. Fake ARM/Graph readbacks
establish script behavior, not Azure acceptance of declarations or effective
service permissions.

### Explicit remaining checks and limitations

Recorded tenant/subscription/main/guest IDs came from retained 020a target
evidence. The existing Foundry resource ID is composed from recorded scope,
not a live read. `publisherIpv4Cidr` is a historical `/32` and must be confirmed
or updated before authorized preview/deployment. Names, permissions, capacity
and current target existence remain unverified; unsupported settings must be
surfaced, not silently replaced.

Checkpoint 2 needs authorized discovery/actual what-if, user review before
apply, permanent directory registration/federation, closed bootstrap/final
configuration, remote Linux build/publication and critical live readback.
Readiness may take time: retain and distinguish the earlier unresolved
platform HTML 503 pattern from the repaired proof-fixture JSON 503. The
operator guide documents bounded safe-read rechecks without mutation replay.

Checkpoint 3 needs authenticated main/guest workflows, real same-ID owner
isolation, protected image delivery, persistence across controlled restart,
logout/account switching, and model-disabled enforcement. Positive preview/
thumbnail/PNG delivery may require a small deterministic operator-side fixture;
none has been seeded and no production test route is introduced. Unavailable
live identity/operation cases retain their 020b offline evidence rather than
being relabeled as hosted passes.

Only after satisfactory basic functionality should authorized temporary
30-minute policy and separate guest-removal checks run. Restore/read back
480 minutes, zero refresh grace and main/guest access, then verify fresh
sign-ins. No eight-hour lifetime has been observed. Model inference and real
hosted conversation/generation/recovery remain separately authorized 020d.
Actual upload/memory/deadline behavior and costs remain live follow-up work;
offline settings are not capacity, billing or reliability guarantees.

## Subsequent authorized 020b afterthoughts

The user subsequently authorized multiple configured guest IDs, coherent safe
application JSON logging and offline monitoring preparation as **020b
afterthoughts**, before proceeding with deployed 020c work. The original
checkpoint evidence above remains historical, not evidence for the extension.
See the [afterthought record](020b_results.md#authorized-afterthoughts-guests-and-coherent-logging)
for current verification and the replacement local package.

The current declarations include workspace-based Application Insights,
managed-identity ingestion, scrubbed Front Door access diagnostics and a
post-ingestion four-day analytics/total table-retention check/update script.
The [operator guide](../infra/application/README.md#coherent-logs-and-short-retention)
documents the 30-day workspace bootstrap, materialization requirement, Azure
retention-lowering grace, JSON query and exact live checks. No cloud
declaration, ingestion or retention setting has been applied or accepted.

## Checkpoint 2 preparation: Authorized installation and read-only preview

The user confirmed publisher address `86.45.13.23/32`, approved installing the
pinned application-local SWA CLI, and then explicitly authorized read-only
Azure preflight/what-if. **Provisioning, directory changes and publishing have
not been authorized or performed.** This section updates the historical
checkpoint-1 limitations above; it does not claim checkpoint-2 completion.

### Local tooling and preview corrections

`npm --prefix .\infra\application ci --no-audit --no-fund` installed 376
packages without changing the manifest/lockfile. npm reported deprecated
transitive dependencies and an unapproved `keytar@7.9.0` installation script;
no additional script approval or dependency upgrade was performed.

The installed package declares `dist/cli/bin.js` as its executable. The
publisher previously selected `index.js`, which only exports the runner and
can exit successfully without doing any work. The publisher now uses
`bin.js`; the real executable reports **2.1.0**, and its local deploy help
confirms the production-environment, configuration-location and no-keychain
options. No publication was attempted.

The initial cloud preview reached a JSON parsing failure. Independent
provider/Foundry response checks returned valid JSON; Azure CLI's what-if
command instead needs `--no-pretty-print` before its selected JSON output
format takes effect. The shared preview invocation now supplies that flag
for both subscription and resource-group previews. The fake CLI reproduces
the human-readable default, so the existing preview tests exercise this
failure rather than accepting an unrealistic JSON-only fake.

Focused preview/session-preview/publisher-prerequisite regression:
**3 passed, 42 deselected in 23.41 seconds**. The official executable/version
and deploy-help checks were local, with telemetry/update notification disabled.
No full suite was rerun and no Git writes were performed.

### Actual Azure preview

The corrected `deploy.ps1 -Cloud`, **without `-Apply`**, completed successfully:

| Read-only check | Actual result |
|---|---|
| Explicit subscription and tenant | Matched the configured target; no account switching or sign-in. |
| Required resource providers | All seven already registered; no registration performed. |
| SWA location | East US 2 advertised by the provider. |
| Existing Foundry account/model metadata | Exact configured account found; `gpt-5.4-mini` provisioning state `Succeeded`. No inference or model changes. |
| Azure subscription what-if | `Succeeded`: **34 Create, 2 Unsupported, no Modify/Delete** predictions. |

The 34 creates cover the new `ai-collage-prod` group, FC1 Functions plan/app
and configuration, Standard SWA, Standard Front Door and its routing/access
diagnostics, two storage accounts/containers, three managed identities,
Application Insights/Log Analytics, and the host/application-storage role
assignments. The preview retains Python 3.12, 2048 MiB, maximum one
instance/concurrency one and `AI_COLLAGE_LIVE=0`. Application ingress
defaults to deny during bootstrap; SCM allows only the confirmed `/32`.

The two `Unsupported` predictions are **role-assignment identity/name
resolution limitations**, not a claim that Azure rejects the roles:

| Intended grant | Scope and unresolved dependency |
|---|---|
| Host identity: Monitoring Metrics Publisher | New `clg-nk75-prod-insights` component only; the new host principal ID is not yet available. |
| Workload identity: Cognitive Services OpenAI User | Existing `ai_nk_2026/nkfoundry26` only; the new workload principal ID is not yet available. |

These are reviewed declarations, not successful grant readbacks. No existing
Foundry account/model modification or broader role grant is proposed.
What-if is not proof of regional capacity, successful resource creation,
Entra permissions, remote Linux dependencies, authenticated functionality,
logging ingestion/scrubbing or effective retention. Some auth/site values
are redacted or remain ARM expressions until deployment; actual readback
remains required. The four-day table-retention target is a later,
post-ingestion operation, not a result of this preview.

Actual machine-readable preview and console/error evidence are retained in
the session artifacts as `020c-whatif-bootstrap.json`,
`020c-preflight-json-20261201.log` and `020c-preflight-20261201.log`.
No Azure resources, permanent registration, user assignments, packages or
retention settings have been created/changed. User review of this actual
preview was presented with the proposed sequential checkpoint-2 scope. The
user selected **"Stop after preview"**. Work is paused here; provisioning,
directory changes and publication require fresh authorization.

## Checkpoint 2: Authorized provisioning and publication

The user subsequently authorized provisioning resources, configuring sign-in,
publishing Functions/SWA and running interim automated checks sequentially,
without routine approval pauses. Bounded evidence-led adjustments are included;
unexpected scope, permissions or capacity changes remain stops. This supersedes
the earlier preview-only stop, not the remaining human acceptance boundary.

Execution starts from the reviewed bootstrap and
`build-67044cba979841149fd0bdd2faa54d74`. Eight-hour sessions, disabled models,
the existing main/guest accounts and no Git writes remain unchanged. Temporary
session/guest-removal checks and checkpoint-3 browser acceptance are not part
of this authorization.

### Provisioning and permanent sign-in

- Closed bootstrap apply succeeded. Actual bootstrap readback passed for
  Python 3.12/2048 MiB, maximum one instance/concurrency one, no always-ready
  instances, identity-based deployment/storage, all four scoped roles,
  monitoring bindings/scrubbing, denied application ingress, the publisher
  `/32`, disabled basic authentication, Hosted/model-disabled configuration
  and the 480-minute fixed/zero-refresh-grace policy.
- Created the dedicated `clg-nk75-prod-signin` registration and enterprise
  application. Non-secret object/client IDs were recorded immediately in
  `prod.json`, without staging. Configured the exact generated gateway
  callback, secretless auth-identity federation and assignment-required
  admission. A separate Graph read confirmed exactly the two approved
  main/guest assignments and no unexpected application role. No identity
  consent grant or tenant-policy change was performed.
- Final preview succeeded: 15 Modify, 19 NoChange and the same two
  Unsupported role predictions. The substantive intended changes were the
  AAD provider/admission and exact Front Door ingress rule; other differences
  were unresolved references and service-populated/default properties.
  No resource Create/Delete or scope expansion was proposed. The role
  predictions remain unresolved by what-if's reference evaluation even
  after identity creation; actual role-inventory readback passed.
- Final apply and full configuration readback succeeded, including permanent
  registration/callback, issuer/audience/approved users, federation, exact
  Front Door ingress, unchanged publisher restriction, all identities/roles
  and eight-hour/model-disabled settings. Publication then started from the
  reviewed artifact; success is not claimed before the following checks.

Gateway: `https://clg-nk75-prod-b8eabag6f8drazfz.z03.azurefd.net`.
Detailed console evidence remains in session artifacts
`020c-bootstrap-apply-20261201.log`, `020c-bootstrap-readback-20261201.log`,
`020c-directory-20261201.log`, `020c-final-preview-20261201.log`,
`020c-final-apply-20261201.log` and `020c-final-readback-20261201.log`.

### Targeted publisher repair

The first publication stopped in installed Functions Core Tools **4.17.0**
with `System.ArgumentException: Destination is too short` in
`PythonHelpers.VerifyVersion`/`StringBuilder.AppendLine`, while creating the
local deployment archive. The real app still indexed zero functions and
the sequential publisher had not reached SWA.

The installed Python is 3.12.10, but `python3.exe` also resolves to a Windows
Store alias that reports Python unavailable. Core Tools' published helper
enumerates interpreter names and shares a StringBuilder between its output
callbacks. Rather than install/upgrade anything or change Python environments,
the publisher now resolves the first existing `python.exe` on PATH and passes
its exact path through Core Tools' supported
`languageWorkers:python:defaultExecutablePath` process override. The previous
value is restored on success or failure; remote Linux dependency installation
and deployed settings are unchanged.

Focused executable-selection/restoration/missing-tool checks:
**3 passed, 44 deselected in 2.78 seconds**. The first test run caught multiple
PATH matches being joined; selecting one executable corrected that before the
cloud retry. Fake-cloud fixtures now start with null directory IDs rather than
adopting the real IDs written by deployment; bootstrap/final fake readback:
**2 passed, 45 deselected in 11.75 seconds**.

Only Functions publication was retried after inspecting partial state.
`020c-publish-20261201.log` and
`020c-functions-publish-repair-20261201.log` retain the corresponding
pre-failure configuration checkpoints; the errors are recorded here and the
retry's complete remote build/tool response is retained separately below.

### Actual publication and interim checks

The targeted Functions retry completed Oryx build/post-build validation,
package upload and remote indexing. Core Tools then exited 1 after its
built-in direct-origin health checks received Forbidden. Its response
explicitly reported successful deployment before the health warning.
A separate ARM read confirmed all **12 real Python Functions** and their
expected routes; no Functions publication was replayed after that success.
The complete tool response is in
`020c-functions-remote-build-20261201.txt`.

Web-only publication with the pinned SWA CLI succeeded. ARM reports the
production/default SWA environment **Ready**, at
`witty-bush-0ffc7570f.6.azurestaticapps.net`. Full post-publication
configuration readback passed, preserving all critical runtime, keyless
storage/identity, ingress, monitoring, admission, eight-hour/zero-refresh and
model-disabled settings.

The first gateway checks returned the Front Door platform's HTML 404 rather
than the application. Endpoint/route/rules reported successful provisioning
but edge deployment `NotStarted`; resource health also reported Available.
Those are not interchangeable with HTTP readiness. After a bounded delayed
observation, the final safe read at **11:29:33 UTC** returned 200 without any
further deployment or relaxed restrictions. No platform 503 was observed in
these checks; the earlier proof's unresolved 503 behavior is not disproved.

The full verifier then passed:

| Actual request | Result |
|---|---|
| Gateway `/` | 200 and the built application shell, not a platform placeholder. |
| Gateway `/api/session` with forged principal/forwarding headers | 401. |
| Direct Functions `/api/session` with forged headers | 403. |
| Direct SWA `/` | 403. |
| Gateway missing JavaScript asset | Real 404, not successful SPA HTML. |
| Cookie-free gateway sign-in start | 302 to Microsoft with the exact permanent client, gateway callback, `code id_token` and only `openid profile email`; no redirect followed or cookies retained. |

The Browser canvas loads the real UI. Its first access check timed out;
one ordinary **Check access again** reached **Sign in to continue** and
**Sign in with Microsoft**. No automated sign-in/consent was attempted and
no user cookies or credentials were collected.

Actual Log Analytics queries confirmed **84 native Functions traces**,
with **zero application JSON events** before an authenticated application
request. This establishes host telemetry ingestion, not the yet-unperformed
application JSON/correlation check. After `AzureDiagnostics` materialized,
`retention.ps1 -Cloud -Apply` successfully set and read back **four-day
analytics and total retention** on all nine selected telemetry tables.
The workspace bootstrap remains 30 days; table presence/retention is not
proof that gateway records or scrubbed values have arrived.

A single delayed ingestion observation then found **five actual
`FrontDoorAccessLog` records**. A follow-up aggregate query confirmed that
both `clientIp_s` and the whole `requestUri_s` contained only asterisks in
all five records; no raw IP/URI values were exposed by the verification.
Thus real gateway ingestion/scrubbing and four-day table retention are
verified. Application JSON parsing/request correlation still needs an
authenticated application request, not another anonymous Easy Auth denial.
The delayed count and scrub classifications are retained in
`020c-gateway-ingestion-recheck-20261201.json` and
`020c-gateway-scrubbing-20261201.json`.

Further evidence is retained in `020c-swa-publish-20261201.log`,
`020c-postpublish-readback-20261201.log`,
`020c-boundary-and-edge-status-20261201.json`,
`020c-frontdoor-activity-20261201.json`,
`020c-http-verification-ready-20261201.log`,
`020c-retention-20261201.log` and
`020c-telemetry-counts-and-scrubbing-20261201.json`.

### Handoff boundary

Resources, permanent sign-in configuration and both real code packages are
deployed. Automated configuration, anonymous routing/ingress and sign-in
handoff checks passed. Basic main-account sign-in/project/photo smoke,
actual application JSON/correlation and the remaining hosted acceptance
checks are not claimed. No shortened sessions, guest removal, model calls,
archive imports, resource deletion or Git writes occurred. Created directory
IDs and the bounded publisher repair are unstaged; the user's index is
preserved. Only user acceptance closes the phase.

### Main-account smoke: photo delivery and reopen blocked

The user signed in through ordinary Edge, accepted personal consent without
organization-wide consent, and created `main-smoke-1`. The workspace reported
Saved, two photos and a 1200x1800 canvas. Photo labels 1 and 2 appeared but
their images did not; reopening subsequently showed **Backend request timed
out**. The user had not signed out. The empty Current collage is expected
with generation disabled, but missing original photos are not. Generic
workspace-banner wording is deferred rather than mixed into this diagnosis.

Read-only queries for **2026-12-01 11:55-12:02 UTC** established:

| Evidence | Actual observation |
|---|---|
| Application JSON | Seven compact `log_version=1` completion events parse successfully, each with a request ID and a matching native `AppRequests.OperationId`. This now establishes actual application ingestion and invocation correlation, not only host telemetry. |
| Successful application work | Project creation returned 201 with 439.942 ms handler time; initial project detail returned 200 in 107.956 ms; conversation detail returned 200 in 118.315 ms. Two session and two collection reads also returned 200. Creation completed; do not replay Create. This is not a successful original-photo read. |
| Gateway failures | Two API-origin GETs completed at 11:59:03 UTC with 503 after 60.363 and 60.378 seconds. At 12:00:08 UTC another API-origin GET ended as 499 / ClientDisconnected after 19.632 seconds, consistent with the UI's 20-second read deadline. |
| Dispatch evidence | Native execution traces contain the successful project invocation but no photo invocation in this interval; no application photo completion/failure or `AppExceptions` records were found. This points toward failure before recorded invocation dispatch, not a demonstrated slow Blob read, but does not identify the responsible platform component. |
| Routing and privacy | Failed and successful API requests used the same private-origin rule and `CONFIG_NOCACHE`. All 15 gateway records in the interval have asterisk-only request URI, origin URI and client IP. Consequently the two failed GETs cannot be conclusively identified as the two photo URLs from these scrubbed logs alone. |
| Independent anonymous probes | Nonexistent project/photo routes, including a photo URL with a deliberately non-admitted identity query, returned 401 in bounded cookie-free reads. This verifies anonymous admission, not authenticated photo delivery or a fix. No private photo was fetched. |

The 60-second 503 pattern has therefore recurred after publication; the earlier
anonymous readiness checks did not establish authenticated reliability.
Native request records report result code `0` for these successful
invocations; application JSON supplies the actual HTTP statuses above.
Do not treat native success aggregates as evidence that the gateway failures
did not happen.

Existing platform availability, cold-start and HTTP-scaling detectors did not
establish a cause. Some supplied generic guidance or no-request warnings
despite the independently observed invocations; these are not healthy-host
proof. The absence of always-ready instances is already known, not a diagnosis
or authority to increase capacity.

No application/configuration change, restart, publication, timeout increase,
session-policy change, credential collection, model call or Git write was
performed during this investigation. Existing staging is preserved. Main-account
smoke remains blocked pending more precise failure correlation; checkpoint 2
and hosted acceptance are not complete.

#### Controlled browser follow-up

The user performed bounded read-only checks in the existing authenticated
browser, without sharing credentials:

| Browser observation | Result and limit |
|---|---|
| Workspace Retry | Project detail returned 200 in 5.14 seconds and conversation returned 200 in about 260 ms; both original-photo requests again returned 503 after about one minute. Gateway records at 12:12:36 UTC show 60.366 and 60.380 seconds; no photo invocation was recorded for those attempts. |
| Open one failed image request in a new tab | Photo displayed. Its response was recorded as application `photo` / 200 at 12:18:51 UTC, 1181.931 ms handler time, 286462 bytes. At least that original is stored and readable through the protected route; this does not establish both originals or normal workspace delivery. The failed request's response text was `The service is unavailable.` |
| One embedded image in the photo tab | A second copy displayed, with `crossOrigin=anonymous` set before its URL. The user observed 200, image/jpeg, no-store and 416 ms. An embedded-image/CORS request is therefore not sufficient by itself to reproduce the failure. |
| Two simultaneous copies in the photo tab | Both displayed with distinct diagnostic query values, returning 200 in 6.65 and 6.04 seconds. The application recorded successful photo handlers at 12:27:33 UTC in about 1.17 and 1.58 seconds. These were two copies of the opened original, not a reconstruction of the complete workspace request sequence. Generic two-image concurrency alone is not a proven cause. |
| Refresh the original workspace | Project appeared, but both photo requests still returned 503 after about one minute. The gateway recorded another pair at 12:33:52 UTC. Successful isolated/probe reads did not repair the actual UI workflow. |

Across the observed API-origin requests, successes and failures used the same
Amsterdam Front Door POP, HTTP/2 client protocol and origin address. Six
503 responses were recorded from the initial smoke and two controlled
workspace attempts, each around 60 seconds. A wider application-event query
found successful isolated/probe photo reads but no delayed application
photo-failure events; absence of such events is still not an internal Azure
root-cause trace.

No speculative serialization, CORS relaxation, capacity increase, restart or
republish was applied. The remaining distinction is between the normal
workspace request sequence/context and the successful direct/probe reads.
Further comparison should use selected non-secret request metadata, not
cookies, Authorization headers, HAR exports or additional photo contents.

#### Later evidence and the end of temporary browser probes

The user subsequently reported that a conversation GET plus **two different
originals** succeeded from the photo tab: conversation 200 and photos 200 in
**7.26/6.95 seconds**. Two unchanged original URLs requested in the existing
workspace document also succeeded in **5.83/6.5 seconds**. These weaken a
generic scale-down, CORS, URL-query or simple three-request-count explanation;
they do not establish another root cause.

A temporary, session-only lifecycle tracer then distinguished decoded in-page
reuse from actual delivery. After manual successful reads, ordinary SPA reopen
displayed already-complete images without new resource records. That was not
recovery of the failing network path. A fresh Projects-page load and normal
opening instead started both photo requests within milliseconds; each waited
about 60.4 seconds for a genuine 503, rather than spending that minute queued
in the browser.

React's initial detached source assignment followed by its connected commit
assignment matches installed React DOM behavior. An explicit temporary
experiment suppressing only the pre-mount assignment **did not help**: both
photos still failed, with resource durations **60393.4/60426.8 ms** and roughly
60-second response-start waits. No deferred-source workaround is being shipped,
and React double assignment is not an established cause.

At **13:17:51 UTC** the user explicitly ended browser variations and approved
scoped built-in diagnostics for the whole initial-load timeline, including
Python instrumentation/redeployment. No further temporary Console scripts,
prototype patches or diagnostic URL variations are requested.
The safe earlier correlation extract/lifecycle evidence remains in session
artifacts `020c-photo-delivery-trace-references-20261201.json` and
`020c-photo-lifecycle-evidence-20261201.json`; the negative pre-mount experiment
is additionally recorded above.

#### Built-in diagnostics implementation and offline verification

The web entrypoint now starts document-local instrumentation before React and
the initial session read. Shared API transport records request start, received
headers, parsed-body completion and bounded error categories, distinguishing
timeouts/aborts from HTTP failure. Only validated request/edge correlation IDs
are copied from headers. Passive native image/resource observers record
attachment/load/error and request/response/transfer times, including original
photo numbers and decoded/connected state. Navigation is classified without
retaining project paths.

**Load diagnostics > Download diagnostics** exports the last **300 events**
with UTC page origin and relative times. It makes no telemetry request and
uses no durable browser storage; access loss/account replacement clears the
retained timeline. Payloads, raw URLs/query strings, account/project identifiers,
photo contents, cookies and credentials are excluded. Existing image URLs,
source assignment, CORS, ordering/concurrency, authentication and deadlines
remain unchanged.

Python now emits `request_started` before authorization/storage work, timed
start/end stages around authorization, storage/project/conversation scopes,
initial reads and async worker dispatch, and the existing completion/error
events. A random process-local `worker_id` distinguishes Python workers.
Events remain single-record JSON through existing host handlers; there is no
new exporter, SDK, telemetry table or retention change. Scope stage `ok`
means normal return, not necessarily successful HTTP status. No Python code
can catch a request that never reaches it; missing entry still needs native/
gateway evidence rather than a claim about a specific Azure component.

Offline checks before publication:

- **34** focused Python logging/project-route tests and **70** access tests
  passed. The new blocked-photo test observes entry and an unfinished read
  stage before the mocked operation returns; privacy, root handlers, async/
  lease-thread correlation and unchanged delivery/admission are covered.
- **104 distinct browser tests across six files** passed, covering diagnostics,
  transport, conversation, workspace, session and ordinary navigation.
  The three diagnostics tests were additionally rerun with navigation.
  Type checking and lint passed.
- Fresh Hosted package
  `infra\application\.artifacts\build-ecb64e89608b485ba88e05d035763cf3`
  built successfully. Both changed Python sources match their packaged hashes;
  imports from that package and all **12** route registrations passed offline.
  The built UI contains the diagnostic control/resource observer.

Only the scoped diagnostic code publication is authorized here. This does not
resolve the 503, close main smoke or establish hosted acceptance.

#### Diagnostic publication and live readiness

The reviewed package above was published sequentially, Functions first and
then Web, without changing infrastructure, capacity, authentication, sessions,
model enablement or application loading behavior.

Functions deployment began at **13:31:45 UTC**. The remote pipeline completed
build/validation/package upload and reported all **12** indexed functions at
**13:32:21 UTC**. Core Tools then repeated its known direct-origin health check,
received **Ip Forbidden** and exited 1 despite explicitly reporting successful
deployment. Independent ARM read at **13:35:43 UTC** confirmed all twelve real
routes. No Functions publication was replayed and ingress was not relaxed.

Web-only publication succeeded. At **13:39:08 UTC**, the real gateway shell
referenced `/assets/index-C9o5kZ18.js`; its complete response bytes matched the
reviewed local bundle's SHA-256. The production SWA environment reported
**Ready**. Post-publication configuration readback passed, and the ordinary
anonymous verifier again returned gateway shell **200**, gateway API
spoof/anonymous denial **401**, direct Functions **403**, direct SWA **403**
and missing asset **404**.

Evidence remains in session artifacts:

- `020c-diagnostics-functions-publish-20261201.log`
- `020c-diagnostics-web-publish-20261201.log`
- `020c-diagnostics-boundaries-20261201.log`
- `020c-diagnostics-live-verification-20261201.json`

The next step is **one normal human-led fresh Projects/project opening**,
followed by the built-in diagnostic download and narrow server/gateway
correlation. No authenticated reproduction or new entry/stage ingestion is
claimed from the anonymous readiness checks. The photo 503 remains unresolved;
main smoke, checkpoint 2 completion and hosted acceptance remain blocked.
The user's staging/history/branches, original photos and archived data are
preserved. No Git writes or model calls occurred.

#### First built-in report: one original succeeds, one fails

The user supplied `collage-load-diagnostics.json`, captured at
**2026-12-01 13:57:19.630 UTC**, from a fresh page originating at
**13:55:17.396 UTC**. Photo 2 appeared normally for the first time in this
workspace flow; photo 1 retained the minute-long 503. All 32 browser events
were retained, with zero dropped events.

| Same normal workspace opening | Photo 2 | Photo 1 |
|---|---|---|
| Browser result | 200, loaded and decoded | 503, image error |
| Full resource duration | 986.6 ms | 60401.6 ms |
| Time before HTTP request start | 3.7 ms | 3.6 ms |
| Request-to-first-response wait | 651.2 ms | 60394.8 ms |
| Response-body transfer interval | 331.7 ms | 3.2 ms |
| Browser transfer size | 286762 bytes | 327 bytes |
| Recorded Python/native photo invocation | One completed 200; 255.695 ms handler, 286462 response bytes | No second entry, unfinished photo stage, completion or native invocation recorded in the bounded window |

Both images were attached in the same mutation-observer callback, with
`crossOrigin=anonymous`, incomplete/undecoded state, and resource starts only
**0.3 ms** apart. The photo 2 result includes a full network transfer and a
decoded load event; unlike the earlier SPA reuse case, this is actual normal
delivery, not merely already-decoded in-page reuse.

Read-only Azure queries for **13:55:10-13:57:30 UTC** correlated all five
fetch request IDs from the report. Session, collection, project and conversation
returned 200; their browser requests took approximately **144/239/263/266 ms**.
The image-error session recheck also returned 200 in **146 ms**. All recorded
application requests, including the successful photo and before/after session
checks, used the same random Python `worker_id`. The worker had also served an
earlier collection request at 13:55:11 UTC. A whole-application cold start,
expired browser session or minute-long browser queue does not explain this
particular split result.

Front Door recorded the matching API-origin photo pair: successful 200 in
**0.950 s** and 503 in **60.365 s**, with the latter waiting **60.364 s** for
its first response. Both used the same Amsterdam POP, origin address,
private-origin rule, HTTP/2 client protocol and `CONFIG_NOCACHE`, with
`errorInfo=NoError`. Their safe tracking references are retained in the
correlation artifact; the failed reference ends `1u2r`, the successful one
`1u2s`. There were **zero AppExceptions** in this window. Native request result
code `0` is still not the application's HTTP status.

The new request-entry/stage ingestion is now verified on real synchronous
handlers: the successful photo has authorization, project-scope and photo-read
start/end records. The failed photo is **not** represented by an entered
Python read stage that waited a minute. This strengthens the evidence for a
failure before recorded Python dispatch, in the Azure-side request path;
it does not identify a particular hosting/authentication/queueing component
or prove absence of all possible telemetry loss.

One separate observability limitation is visible: the successful asynchronous
conversation has its request entry, outer `worker_dispatch` stage and completion,
but nested thread-stage records were not present in the Azure result. Do not
interpret that as those operations not executing, or generalize the synchronous
photo stage coverage to all background-thread telemetry.

Browser UTC derives from the client clock. Correlation uses the exact fetch/
edge IDs and a bounded time window; do not subtract browser and server absolute
timestamps as if their clocks were perfectly synchronized.
Safe generated evidence is retained in session artifacts
`020c-mixed-photo-server-evidence-20261201.json` and
`020c-mixed-photo-correlation-summary-20261201.json`.
No additional browser experiment, private-asset fetch, application publication,
hosting-setting change, model call or Git write was performed for this follow-up.
The defect and hosted acceptance remain open.

#### Concurrency and gateway clarification

The proposed HTTP-concurrency 1-to-4 trial is a reversible diagnostic, not an
established cause or an executed change. One is Microsoft's documented Python
Flex default: it limits executing HTTP invocations per instance, not the
browser's concurrent connections. With one allowed instance, a short burst
should be served serially rather than disappear for a minute. Earlier
successful parallel-photo and conversation-plus-two-photo checks are material
counter-evidence to any claim that concurrent requests necessarily fail.

Read-only ARM inspection at **14:18:11 UTC** confirmed that the actual Front Door
API group has **one enabled origin**, `healthProbeSettings=null`, and a
**240-second** profile origin-response timeout. A health-probe-based refusal to
route is not supported by this configuration. Front Door can nevertheless
generate its own errors, and Functions hosting/authentication can return errors
before Python entry. The observed 60-second/`NoError` pattern does not itself
conclusively distinguish every such component.

Microsoft documents optional `X-Azure-OriginStatusCode`, internal-error and
external-error response headers, enabled by a client `X-Azure-DebugInfo: 1`
request header. Those fields were not collected for the failing native image;
do not imply retrospective access to them. The configuration readback is retained
in `020c-gateway-health-configuration-20261201.json`. No production setting was
changed during this clarification.

#### Approved controlled HTTP-concurrency trial: configuration applied

The user explicitly approved the bounded 1-to-4 trial after staging the
preceding work. This is separate authorization for changing HTTP concurrency,
not an increase in instance count/memory, a new model allowance or acceptance
of the root-cause theory.

- Updated the Bicep target and deployment summary to **4**. Normal readback
  expects 4; `-ExpectedHttpConcurrency 1` is an explicit read-only expectation
  for baseline, rollback and the agreed control, not a setting mutation.
- Focused offline deployment checks passed: **15 passed, 36 deselected**,
  including compiled capacity, matching/mismatching control expectations and
  unchanged protected-readback checks. No full application suite was rerun.
- Baseline full cloud readback passed at **1**. The only write was the
  supported Azure CLI `functionapp scale config set` command with explicit
  subscription/RG/app and
  `--trigger-type http --trigger-settings perInstanceConcurrency=4`.
  The documentation's example value 10 was not used. Apply began at
  **14:37:42 UTC**; post-change checks completed at **14:39:18 UTC**.
- Before/after SHA-256 fingerprints matched for runtime/deployment and other
  capacity, managed identities, complete web configuration, authentication and
  application settings. Raw settings/credentials were not saved in that
  evidence. Maximum **one instance**, **2048 MiB**, **no always-ready
  instances**, eight-hour sessions and `AI_COLLAGE_LIVE=0` remain unchanged.
- Full post-change readback passed at 4. Public shell returned 200, forged/
  anonymous gateway session 401, direct Functions 403, direct SWA 403 and a
  missing static asset 404. These checks do not establish authenticated photo
  delivery.
- No Functions/UI package was republished; image loading, URLs, request
  ordering, timeouts and diagnostic collection are unchanged. The user's
  staged diff fingerprint was unchanged; new trial edits remain unstaged.

The user also identified Front Door's optional origin-status debug header as
valuable. It requires the client `X-Azure-DebugInfo: 1` request header; native
HTML photo images cannot attach custom request headers. Adding it only to
API fetches would not capture the failing native photo's origin status.
No fetch/blob replacement or additional diagnostic transport was introduced
during this single-variable trial.

**Browser budget remains unconsumed:** at most three fresh ordinary project
loads at 4, using actual successful photo network requests rather than decoded
image reuse. Stop at the first recurrence and restore 1; do not try higher
values. If all three pass, perform one control load at 1, restore 4 and perform
one final load. The control is not yet executed. Neither a practical mitigation
nor a clean short run alone establishes root cause or closes hosted acceptance.
If rollback becomes the retained state, reconcile source/readback accordingly.

Session evidence: `020c-concurrency-1-to-4-20261201T143629.json` and
`020c-concurrency-1-to-4-apply.log`. The narrowly scoped session helper
`020c-set-http-concurrency.ps1` verifies the expected current value, protected
fingerprints, full readback and anonymous boundaries for an authorized 1/4
transition. It must not be replayed as another experiment outside this budget.

#### Concurrency-4 browser observations: three initial loads succeeded

The first supplied report was captured at **14:42:33.401 UTC**, with 23 events
and no dropped events. It records actual overlapping native-image requests:

| Original | Browser HTTP result | Network duration | Transfer bytes | Loaded/decoded |
|---|---|---|---|---|
| Photo 1 | 200 | 1039.5 ms | 406398 | Yes |
| Photo 2 | 200 | 1078.8 ms | 286762 | Yes |

These are not reused decoded images: both started incomplete, have nonzero
network transfers and completed with decoded images. Their resource starts
were 0.4 ms apart. Session, detail and conversation fetches also returned 200,
in **4160.1**, **1208.2** and **253.9 ms** respectively. Photo duration is not
total navigation time: diagnostics started 13719.9 ms after navigation origin,
and both photos were decoded by 20298.2 ms. No new startup/performance
experiment was added for that separate observation.

One bounded server query returned 43 safe records for **14:41:50-14:43:00 UTC**.
All three fetch request IDs matched application completions. Both photo
invocations completed with structured HTTP 200 on the same Python worker, in
**235.124 ms** and **196.290 ms**, delivering **406098** and **286462** body
bytes. Their logged execution intervals overlapped by approximately **196 ms**.
Thus the new setting permits real overlapping handler execution, not just
overlapping browser connections. Five API-origin Front Door records returned
200 with `CONFIG_NOCACHE`/`NoError`; photo gateway durations were **1.035** and
**0.991 seconds**. No AppExceptions were recorded in that window.

The Python worker differs from the earlier failing report. That does not
establish why it changed or exclude a worker-refresh effect; the approved
control remains important. Native image response IDs are not directly exposed
to the collector; photo association uses the narrow window, matching counts and
distinct body/transfer sizes, not an invented captured header.

The user subsequently reported that the **next two ordinary reloads also
succeeded**, with DevTools image durations between **650 ms and 1.2 seconds**.
Only the first report has been independently inspected; do not imply that
JSON reports for attempts 2/3 were supplied. This consumes the three-load
initial budget, not permission for another three reloads.

The agreed temporary return from 4 to 1 then completed for exactly one
ordinary control load, with the user told to wait for readiness. Before/after
protected fingerprints matched, full readback passed at 1, and all five
anonymous shell/access-boundary checks passed. Current live concurrency 1 is
the deliberate temporary control; the declared normal target remains 4.
The single authenticated control load has not yet been performed. No setting
above 4, extra browser variation, package publication or model call was made.
The control/final result and hosted acceptance remain pending.

Evidence: `020c-concurrency-four-load1-server-evidence-20261201.json` and
`020c-concurrency-four-load1-summary-20261201.json`. A PowerShell console
formatting error occurred after the server response was saved; the saved
response was parsed locally without repeating the cloud query.
Control readiness: `020c-concurrency-4-to-1-20261201T144726.json` and
`020c-concurrency-4-to-1-control.log`.

#### Single concurrency-1 control reproduced the failure; 4 restored

The user performed the single agreed ordinary control load. Its report,
captured at **14:54:30.202 UTC**, has 27 events and no dropped events:

| Original | Browser HTTP result | Network duration | Outcome |
|---|---|---|---|
| Photo 1 | 200 | 1188.3 ms | Loaded and decoded; 406398 transfer bytes |
| Photo 2 | 503 | 60585.3 ms | Image error; 327 transfer bytes |

Both resource starts were within 0.5 ms; the failing request spent about
60.57 seconds awaiting response headers, not queued in the browser. All four
API fetches returned 200, including the post-error session check in 677.6 ms.
This reproduces the earlier failure shape, now on the other original, rather
than identifying one consistently unreadable image.

One read-only query over **14:52:50-14:54:45 UTC** returned 40 safe records.
All four browser fetch IDs matched application completions. Exactly one
photo entry/completion and its native invocation were recorded: HTTP 200,
**258.695 ms**, **406098 body bytes**. There was no second recorded photo
entry/native invocation in that window. The same worker served the surrounding
requests and post-error session check. Front Door recorded the failed request
as **503**, **60.505 seconds**, **60.504 seconds TTFB**, `NoError`,
`CONFIG_NOCACHE`, with reference
`20261201T145314Z-r1bcc48df4c52lffhC1AMS4bbc00000001e00000000014yh`.
No AppExceptions were recorded.

The approved restoration to **4** began at **14:57:13 UTC** and completed
configuration/boundary checks at **14:59:00 UTC**. All five protected
configuration fingerprints matched before/after, full readback passed at 4,
and shell/gateway-session/direct-Functions/direct-SWA/missing-asset responses
remained **200/401/403/403/404**. The declared normal target and actual live
setting are again both 4. No package was republished.

This controlled reversal is strong evidence that the concurrency setting, or
the platform admission/dispatch behavior it affects, is implicated in this
deployment. It does not identify a specific Azure internal defect or mean that
supported concurrency 1 should inherently reject overlapping requests.
The trial covers this two-photo workload; it is not evidence that every
supported six-photo/model-enabled workload is satisfactory.

**Remaining budget: exactly one ordinary final load at 4.** No additional
control reversal, higher value, Console probe or new model allowance follows
from this result. The authenticated final load and hosted acceptance remain
pending; do not describe the trial as finished before that final result.

Evidence: `020c-concurrency-one-control-server-evidence-20261201.json`,
`020c-concurrency-one-control-summary-20261201.json`,
`020c-concurrency-1-to-4-20261201T145551.json` and
`020c-concurrency-1-to-4-final.log`.

#### Final restored-4 load succeeded; capacity policy remains open

The user reported that the single final reload at 4 succeeded and explicitly
said further diagnostic-report analysis was unnecessary at this stage.
The agreed bounded sequence is complete: three initial successes at 4, one
failure after restoring 1, and one final success after restoring 4. No further
browser loads, telemetry queries or configuration changes were initiated for
the ensuing capacity/threading discussion.

The user explicitly does **not** consider the issue fully resolved until the
concurrency choice and scaling/threading implications are understood and a
sound policy is agreed. Current live/declaration/readback target remains 4.
It is a demonstrated mitigation for this two-photo workload, not validated
six-photo/history/model-enabled capacity or a proven Azure internal cause.

Read-only source review confirms eager original-photo images, lazy-loaded
history thumbnails, synchronous photo/project/session handlers executed by the
Functions Python worker, and asynchronous conversation/preview/thumbnail
handlers that offload blocking work through `asyncio.to_thread`.
HTTP admission, Python executor threads and instance count are distinct limits.
Microsoft's current guidance uses general 2048-MB HTTP concurrency 16, with a
Python-specific default of 1, and recommends workload-based tuning. A proposed
16 therefore has a documented sizing reference but remains an unapproved,
unmeasured starting policy for this mixed I/O/rendering application.
HTTP functions scale together; raising the currently-one maximum permits
on-demand scale-out rather than reserving that many instances. No higher
concurrency, additional instance, worker-process/thread-count change, new test
allowance or model enablement is implied by this discussion.

#### Selected concurrency 16: offline preparation, live 4 retained

After the capacity/threading explanation, the user agreed to 16 HTTP requests
per instance and maximum one instance. The user subsequently authorized
capturing the 020c results and preparing deployment for 16 while they try a
fresh six-photo project at the current live setting of 4. Their latest changes
were staged before this preparation.

The Bicep declaration, deployment summary and normal readback expectation are
updated to 16, with matching offline tests. Readback explicitly accepts a
matching expectation of 4 for the intentionally retained live state, while
default readback must reject 4 as not yet the new target. The historical
explicit expectation of 1 remains read-only, not a renewed control allowance.
Maximum one instance, 2048 MiB, no always-ready instances, models disabled,
session/authentication/ingress settings and Python execution are unchanged.
No Azure read/change, package publication, automatic workload or model call
was initiated for this preparation. No six-photo outcome or result at 16 is
claimed; the configuration change must wait for the user-led observation
and authorization to proceed.

The user also directed that the scoped browser/Python diagnostics remain
available through 020d. Any later hiding/disabling, particularly visible UI
extras, is to be reversible and configuration-driven. This is a retained
requirement, not implementation of flags or approval for a separate diagnostics
redesign. Existing bounded collection and privacy behavior remain unchanged.

Focused offline verification completed: **18 passed, 36 deselected** using
`tests\infra\test_application_deployment.py` with the
`readback or bicep_compilation or offline_plan` selector. Azure operations in
these tests use the fake CLI; Bicep compiles locally without restore.
The checks cover the compiled 16/one-instance declaration, normal rejection of
live 4, explicit read-only acceptance of 4 and mismatched-expectation rejection.
The staged-diff fingerprint matched before/after preparation, and
`git diff --check` passed. These edits are unstaged; no Git mutation was made.
Capacity acceptance and 020c sign-off remain open.

#### Six-photo observation at live 4: delayed dispatch and another 503

The user created a six-photo project without changing live concurrency 4.
Photos 1, 2, 3 and 6 appeared promptly, photo 5 appeared after over 30 seconds,
and photo 4 failed with 503. They supplied a document-local report captured at
15:27:53.367 UTC with 89 events and zero dropped events.
The document began at 15:01:47.017 UTC and includes an earlier two-photo load;
the new six-photo load followed the project-creation POST at 15:24 UTC.
The earlier collection GET abort corresponds to navigating away, not the
six-photo failure.

All six native image requests left the browser within **4.2 ms**.
Their initial resource-to-request delays were approximately 25-26 ms, not
30-60 seconds. The accompanying conversation GET completed 200 in 452 ms.

| Photo | Browser result/duration | Python handler duration |
|---|---|---|
| 1 | 200 / 1539.0 ms | 199.338 ms |
| 2 | 200 / 1396.0 ms | 233.421 ms |
| 3 | 200 / 1467.7 ms | 290.762 ms |
| 4 | 503 / 60593.8 ms | No recorded photo entry/native invocation corresponding to this failed request. |
| 5 | 200 / 31644.3 ms | 200.266 ms; invocation began late, not a 31-second Python read. |
| 6 | 200 / 1583.5 ms | 287.750 ms |

One narrow read-only telemetry query covered **15:24:15-15:25:40 UTC** and saved
84 safe projected records. All four available fetch request IDs matched
(creation, detail, conversation and the post-error session check). Five photo
entries/completions matched the five successful image transfers by unique
response size and timing; each browser transfer reports the matching body size
plus 300 bytes. Native images do not expose correlation response headers, so
this is not claimed to be direct header-based per-image matching.

The four fast photo handlers had all completed by **15:24:28.208205 UTC**;
their complete bodies had reached the browser by **15:24:28.943 UTC**.
The photo-5 native invocation started only at **15:24:58.181024 UTC** and lasted
207.689 ms. Its Python entry was at **15:24:58.183037 UTC** and completion at
15:24:58.383301 UTC: approximately **29.975 seconds after the last fast handler
finished**. All five photo handlers, creation/detail/conversation and the
post-error session used the same worker
`40ce7dc7-8e94-483a-b34b-0c1162a0dbc2`.

The gateway independently recorded the delayed 200 in 31.558 s
(31.092 s to first byte) and the 503 in 60.495 s (60.494 s to first byte).
The latter reference is
`20261201T152427Z-r1bcc48df4cqfzgnhC1AMSptuc0000000140000000009mmm`.
Both carried `NoError`, which does not establish which component generated
the result. There was no sixth recorded photo invocation or `AppException`.
The post-error session returned 200 in 194.5 ms; its Python handler took
0.687 ms. These observations support a selective pre-invocation
admission/dispatch delay, not four Python photo handlers occupying capacity
for 30 seconds or a 31-second Blob read. They do not prove that host admission
slots had been released when those handlers/bodies completed, nor identify
the precise Azure component, queue, retry interval or internal defect.

The selected 16/one-instance declaration remains prepared but unapplied.
This result strengthens the reason to keep overflow behavior unresolved:
extra headroom may avoid this burst, but is not evidence that requests beyond
the higher limit will resume correctly. No setting, package, Python async/
executor policy or model allowance changed; no further reload was requested.
The next diagnostic focus is the hosting/admission path, using this retained
trace rather than another browser variation or an unsupported Python rewrite.

Session evidence: `020c-six-photo-concurrency-four-server-evidence-20261201.json`
and `020c-six-photo-concurrency-four-summary-20261201.json`.

#### Read-only hosting diagnostic pass after the six-photo failure

The user authorized examining telemetry, explicitly declined an Azure Support
request, and wants a self-contained investigation of settings or code under
our control. No new application requests or live changes were authorized or
performed in this pass.

Platform detectors were queried for **15:24:15-15:25:40 UTC**; one-minute host
metrics cover **15:24:00-15:26:00 UTC**:

| Observation | Meaning and limitation |
|---|---|
| Average CPU 1% in both minutes; maximum memory working set approximately 534 MiB; instance count one. | No observed compute saturation. Minute aggregates cannot exclude short-lived pressure; the returned CPU maximum of zero is inconsistent with its average and is not used. |
| Offline-history detector: host was never offline in the selected period. | No reported host-offline interval, not proof every request had a ready routing target. |
| Execution-error detector: five successful photo executions, zero failed photo executions. | Independently consistent with the invocation evidence; it does not account for the uninvoked 503. |
| HTTP-scale detector: ten HTTP hits, nine 2xx, one 4xx, zero 5xx. | Does not capture the gateway-observed 503 in this result; its bucketed aggregates are not an end-to-end request ledger. |
| Targeted host-warning/lifecycle query returned no matching traces; Front Door again recorded the delayed 200 and 60.495-second 503. | The two gateway records name the Functions origin but have no recorded origin-status field. They do not identify the 503-generating component. |

Some detector conclusions were unsuitable as evidence: Worker Upstream Status
said "Critical"/"100%" while counting zero errors, and the cold-start detector
offered generic, internally inconsistent advice rather than incident startup
events. The processing-latency workflow also omitted the fifth photo from its
latency summary despite the execution detector counting it. These summaries
do not override the retained request-level timings.

The deployed application contract uses a **225-second function execution
timeout** and Front Door declares a **240-second origin response timeout**;
neither is a configured 60-second limit. Microsoft documents separate
[30-second Flex host initialization](https://learn.microsoft.com/azure/azure-functions/flex-consumption-plan#considerations)
and [60-second language-worker startup](https://learn.microsoft.com/azure/azure-functions/functions-scale#function-app-timeout-duration)
limits. The timing resemblance is not evidence that either caused this
incident: successful requests used the existing worker, and no correlated
startup failure was found.

Live readback remains **4/one instance/2048 MiB/no always-ready**. There is no
demonstrated Python timeout or documented configurable admission-queue timeout
to change on this evidence. Increasing concurrency, allowing scale-out, and
limiting client-side request fan-out are distinct controllable mitigations;
none proves the internal cause. A temporary **4/two-instance** comparison is a
candidate next experiment to isolate the scale ceiling without simultaneously
changing per-instance concurrency. It is not approved or performed; the
selected long-term 16/one-instance declaration remains unapplied.

Session evidence: `020c-platform-host-metrics-20261201.json`,
`020c-platform-http-scale-20261201.json`,
`020c-platform-execution-errors-20261201.json`,
`020c-platform-offline-history-20261201.json`,
`020c-platform-upstream-status-20261201.json`,
`020c-platform-cold-start-20261201.json`,
`020c-platform-processing-latency-20261201.json`, and
`020c-platform-host-and-gateway-20261201.json`.

## 020c closeout: User-accepted deployment with limitations

On **2026-12-01**, the user explicitly authorized applying HTTP concurrency
**16 with one instance** immediately and closing 020c with accepted limitations.
The user chose no further time-consuming tests, no Azure Support request and
no two-instance comparison. This is human phase acceptance, not an inference
from scripted checks.

The guarded update began at **16:15:32 UTC** and final configuration readback
completed at **16:16:58 UTC**. The only requested setting change was
`perInstanceConcurrency: 4 -> 16`, through the supported Azure CLI scale-config
command. Before/after protected fingerprints match for runtime/deployment/
other capacity, identities, web configuration, authentication and application
settings. Normal readback passed at the target:

| Area | Final state |
|---|---|
| Functions | Python 3.12, HTTP concurrency **16**, maximum **one instance**, **2048 MiB**, **no always-ready instances**. |
| Model execution | `AI_COLLAGE_LIVE=0`; zero model calls during this rollout. Existing model grant/configuration is not inference evidence. |
| Authentication/session/ingress | Unchanged; Hosted mode, normal eight-hour fixed session, zero refresh grace, existing approved users and protected ingress read back successfully. |
| Application/Python code | No new publication, async conversion, executor/process tuning, UI queuing, automatic retry or timeout behavior. |
| Rollout verification | Configuration readback and matching protected fingerprints only; no new application probes, browser reloads or load campaign. |

### Accepted limitations and uncompleted checks

- The pre-invocation admission/dispatch problem is unresolved. The six-photo
  trace at 4 remains valid evidence of a delayed 200 and a 60-second 503.
  Sixteen supplies headroom; six-photo/history performance at 16 and healthy
  overflow behavior are **not verified**. Intermittent image delays/failures
  are accepted temporarily rather than represented as fixed.
- Remaining hosted main/guest acceptance and temporary shortened-session/
  guest-removal checks were not completed in 020c. User acceptance closes the
  phase without those additional checks; they are not marked as passes.
  Earlier actual sign-in/storage/boundary evidence remains separately recorded.
- Retain the current browser/Python diagnostics through 020d. Any later
  hiding/disabling must be reversible and configuration-driven; those controls
  are not implemented.
- Revisit private photo/thumbnail delivery directly from storage using
  short-lived, read-only, narrowly scoped SAS after model-enabled functionality.
  This is deferred design/implementation, not a feature delivered by 020c.
  Client queuing/retries/timeouts are also not added by this closeout.

020c is **complete and closed with these limitations**. Parent 020 remains open;
020d scope, model enablement/call allowances and pilot acceptance require
separate approval. No Git staging, commits, pushes, resource cleanup or
changes to original photos/archived data were performed.

Rollout evidence: `020c-concurrency-4-to-16-20261201T161406.json` and
`020c-concurrency-sixteen-rollout-20261201.log` in session files.
