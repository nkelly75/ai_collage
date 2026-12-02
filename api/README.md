# Python Functions API

Loopback-only Azure Functions routes create, list and reopen local photo/canvas
projects and expose real conversation/previews. Thin HTTP adapters call the
project/conversation application workflows, coordinating the same engine and
agent used by CLI/replay. No source copies or CLI subprocesses are used.
**Local storage is the default** for the complete web workflow. Explicit
development Blob mode supports that same workflow, including conversations,
history, source selection and stored PNGs, while the API/UI still run locally.
Model access requires explicit `-Live`. In Local mode, creation, source
selection and reads never initialize credentials or make model calls.
Explicit Hosted mode adds application admission and per-user ownership; real
Easy Auth/ingress/service-permission verification belongs to 020c. Functions
route attributes remain anonymous because Easy Auth is the platform boundary,
not because Hosted requests can bypass application admission.

## Setup and start in PowerShell

Use Python 3.12 and Core Tools 4.17.0 or newer 4.x. The original user-run
toolchain steps are in the [tooling guide](../planning/018b_tooling.md).
For a fresh API environment, from the checkout root:

```powershell
python -m venv .\api\.venv
.\api\.venv\Scripts\python.exe -m pip install -r .\api\requirements-dev.txt
.\api\.venv\Scripts\python.exe -m pip check
```

Skip installation when already set up. `api\requirements.txt` includes the
root agent requirements (including engine and keyless model dependencies)
alongside the Functions SDK; the
root `.venv` is not used by the worker.

In a separate PowerShell terminal from Vite:

```powershell
.\api\start.ps1
# Explicitly enable potentially paid conversation stages instead:
.\api\start.ps1 -Live
```

The launcher explicitly selects `AI_COLLAGE_MODE=Local` and `api\.venv`, adds the checkout to the process-local
`PYTHONPATH`, binds **127.0.0.1:7071**, and allows exactly
**http://127.0.0.1:5173** through CORS. It disables Core Tools telemetry,
keeps host secrets local and clears inherited storage/telemetry connections.
It never installs packages or changes global settings, and restores its
environment/cwd on exit, including failure. No activation,
`local.settings.json`, connection string, extension bundle or emulator is needed.
Stop with Ctrl+C; do not terminate unrelated processes occupying these ports.
Live requests use the same backend deployment and noninteractive
`DefaultAzureCredential` path as the CLI. Keep credentials in the backend's
existing environment/sign-in setup, never Vite/browser configuration. This
launcher does not sign in or make a model preflight.

To use another free loopback pair, match the UI's address and API base:

```powershell
.\api\start.ps1 -Port 7072 -UiOrigin http://127.0.0.1:5174
# Separate UI terminal:
$env:VITE_API_BASE_URL = 'http://127.0.0.1:7072'
npm --prefix .\web run dev -- --port 5174
```

`localhost` and `127.0.0.1` are different origins. Do not use wildcard CORS.
The host's printed `localhost` URL is not binding evidence:

```powershell
Invoke-RestMethod http://127.0.0.1:7071/api/projects
Get-NetTCPConnection -State Listen -LocalPort 7071,5173 |
    Select-Object LocalAddress,LocalPort,OwningProcess
```

Expect loopback listeners, not `0.0.0.0`/`::`.

## Storage and request contract

New web projects default to **`.collage-data-web` under the checkout**, regardless
of the terminal directory. An optional **absolute** `AI_COLLAGE_DATA_DIR` selects
an isolated root; blank/relative overrides fail. Set it before starting the API.
There is no discovery/migration of other CLI roots or archives.
Local's owner is `local-dev`; Hosted uses the admitted request identity.
New project metadata is **version 4**, independently of **layout format 3**.
Older project metadata/Blob heads remain unsupported, untouched archives.
For a model-free local smoke check, select a fresh absolute root before launch:

```powershell
$env:AI_COLLAGE_DATA_DIR = Join-Path (Get-Location).Path '.collage-data-web-020b'
.\api\start.ps1 -StorageBackend Local
```

Use the same root after restart; choose another fresh name if already used.

| Route | Result |
|---|---|
| `GET /api/session` | Minimal admitted `{mode,identity}`; Local is explicitly development-only, Hosted returns an opaque stable owner key, never claims/credentials. |
| `GET /api/projects` | `{"projects":[{"project_id":"trip","canvas":{"width":1600,"height":900},"photo_count":2}]}`, sorted by ID. A missing fresh root returns an empty list without creating files. |
| `POST /api/projects` | Multipart create; HTTP 201 with project detail and a `Location` header. Existing IDs are never overwritten. |
| `GET /api/projects/<id>` | `{"project_id":"trip","canvas":{"width":1600,"height":900},"photos":[{"photo_id":1,"width":200,"height":100}, ...]}`. Dimensions are EXIF-oriented. |
| `GET /api/projects/<id>/photos/<number>` | Original imported JPEG/PNG bytes, `no-store` and `nosniff`. No caller-supplied paths. |

POST contains one text field `metadata`, UTF-8 JSON with exactly
`{"project_id":"trip","canvas":{"width":1600,"height":900}}`, at most 16 KiB.
Supply unique file fields `photo_1` through `photo_N`, with 2-6 contiguous
numbers. Field numbers determine selection order, not multipart ordering.
JPEG/PNG files must be single-frame, at most **25 MiB each** and
**40,000,000 decoded pixels**. Actual bytes/decoding are authoritative, not
filenames or MIME headers. Canvas axes are integer **1-4096 pixels**.
Duplicate JSON/form fields, unexpected fields and coerced values are rejected.

The launcher and adapter bound the total request to **160 MiB**, enough for six
25 MiB files and multipart overhead. Installed Functions hosts can reject a
body above their cap **before Python runs**, with an empty HTTP 500 or connection
abort rather than a reliable 413. The UI handles non-JSON/network failures
honestly and offers lookup; it does not automatically retry creation.
Application-handled size failures return 413.

Requests must use the configured local Host. POST also rejects foreign/`null`
browser Origins; origin-less local tools are permitted. These restrictions and
CORS are not authentication. Application failures use
`{"error":{"code":"...","message":"..."}}`: 400 invalid input, 403 forbidden
Host/Origin, 404 missing project/photo, 409 duplicate/busy/invalid saved state,
413 size, 415 media, 422 confirmed model/validation failure, 503 live disabled,
504 confirmed stage timeout, 500 unexpected storage/server failure or uncertain
publication. The error code and saved operation matter, not HTTP status alone.
Unexpected errors are logged without exposing local paths in responses.

Local-mode creation stages photos and the normal empty conversation privately, publishing
the project directory last. Canvas dimensions live only in existing conversation
controls. An OS-held per-project lock rejects competing local creates and conversation
mutations across tabs/worker processes.
Project-list/detail reads do not acquire that mutation guard.
Handled failures clean up owned staging/assets; a killed worker can leave
private staging/unreferenced assets, not a half-published project. There is no
garbage collector or protection against arbitrary CLI writes to this root.
GETs validate existing records without repair or initialization.

## Local and Hosted authentication

Direct workers require exact `AI_COLLAGE_MODE=Local` or `Hosted`; missing/invalid
mode fails as `configuration_error`/500. `start.ps1` is local-only and rejects
inherited Hosted or Azure worker identity settings. Local uses exact loopback
Host/Origin checks and the fixed development owner, not a sign-in/user picker.
It does not accept a spoofed principal to select another owner.

Hosted validates these non-secret operator settings before any storage work:

| Setting | Contract |
|---|---|
| `AI_COLLAGE_MODE` | `Hosted`. |
| `AI_COLLAGE_API_AUTHORITY` | Exact Functions hostname ending `.azurewebsites.net`; 020c must configure/read back origin Host routing. |
| `AI_COLLAGE_UI_ORIGIN` | Exact HTTPS gateway origin, no path, trailing slash or explicit port. |
| `AI_COLLAGE_TENANT_ID` | Canonical nonzero tenant UUID. |
| `AI_COLLAGE_APPROVED_IDS` | Comma-separated nonzero object UUIDs in that tenant, without spaces/empty entries. Include the guest's object in this tenant, not its home tenant. |
| `AI_COLLAGE_MANAGED_IDENTITY_CLIENT_ID` | Designated user-assigned workload identity client UUID. |
| `AI_COLLAGE_STORAGE_BACKEND` | Exactly `Blob`; no Local authoritative fallback. |
| `AI_COLLAGE_BLOB_ACCOUNT_URL` | Exact `https://<account>.blob.core.windows.net`, not the recorded development account; no key/SAS. |
| `AI_COLLAGE_BLOB_CONTAINER`, `AI_COLLAGE_BLOB_NAMESPACE` | Explicit valid private container and environment namespace. |
| `AI_COLLAGE_LIVE` | Absent/`0` disables model work; `1` enables it only under separately agreed live authorization. |

Hosted rejects development subscription/proof-ledger and local trial-budget
settings. `AI_COLLAGE_DATA_DIR`, if set, still requires an absolute path, but
is scratch/guard storage, not authoritative Hosted project data.
Blob and Foundry use only the designated managed identity, with no CLI,
credential-chain or secret fallback. Storage/token connection/read waits are
finite and retries disabled; stage/dispatch budgets are unchanged. The model
endpoint/deployment remain the existing Foundry `gpt-5.4-mini`.

All private routes check the protected Easy Auth principal and allowlist before
constructing owner storage. Invalid/missing identity is 401
`authentication_required`; valid but unlisted/foreign-tenant identity is 403
`access_restricted`, including administrators. Other-owner resource IDs receive
the normal not-found result, without searching another owner's namespace.
Changing email/names/roles does not change ownership; replacing the Entra object
does. No sharing, transfer or administrator override is implemented.

Header decoding is **not authentication**: 020c must configure trusted Easy Auth
principal provenance, Front Door-only ingress, Entra assignment and service
permissions, and verify them with the main/non-admin guest accounts. Do not
deploy these Functions with an unprotected principal-header injection path.
Every Hosted mutation requires exact configured Origin, including multipart;
missing/`null`/foreign Origin is rejected before application work. There is no
permissive credentialed CORS. All private responses/errors are no-store.
The browser's `X-Collage-Identity` header only rejects an account mismatch;
it never selects or authenticates an owner.

### Hosted image delivery

Hosted project detail/create and conversation GET responses include an `assets`
map keyed by `photo:<number>`, `preview:<proposal>` or `thumbnail:<proposal>`.
Each entry contains `identity` (immutable SHA-256), `url` and UTC `expires_at`.
`GET /api/projects/<id>/assets` returns `{project_id,assets}` for all currently
published photos/proposals after normal admission and owner checks. These
responses are `no-store`; descriptors are transient, not saved project records.

The existing workload managed identity signs exact-blob, HTTPS-only/read-only
user-delegation SAS URLs, valid at most ten minutes from authorization. Delegation
keys stay in a bounded, expiry-aware server-process cache. Signing resolves
committed references without downloading image bodies or rendering. Existing
project presence/size checks remain; no new per-image signing HEAD is added.
There is no arbitrary-path signer or account-key fallback.

Hosted photos, previews, thumbnails and PNG downloads read Blob directly, without
app cookies or identity headers. Hosted binary API routes return 404 rather than
proxying bytes; the Local routes below remain unchanged. The UI shares on-demand
batch renewal, preserves displayed images while idle and uses existing access-loss
handling for application 401/403. Blob failure alone does not log the user out.
A copied URL remains a bearer grant until expiry, including after logout/session
expiry. Never put real signed URLs in logs, exports, persistent browser storage
or project records.

The UI clears private state on authentication/admission failure, without
deleting saved work or cancelling server work. Reopened interrupted work
requires manual Check status and never replays mutations. The fixed eight-hour
session, disabled renewal/refresh grace and current-browser logout are platform
policy to deploy/verify in 020c, not a custom application session timer.

## Conversation and recovery

| Route | Request / result |
|---|---|
| `GET /api/projects/<id>/conversation` | `{project_id, revision, live_enabled, messages, baseline, pending, operation, proposals, selection}`. Messages contain stable `id`, `role` (`user`, `assistant`, `activity`), `text`, `kind`, nullable `proposal_id`. Baseline is null or `{proposal_id}`. Pending is null or `{kind, message}` for a question/name confirmation. Operation is the latest unresolved operation, or null. Published proposals contain `{proposal_id,width,height}`; selection contains `{enabled,reason,confirmation,action}`. |
| `POST /api/projects/<id>/conversation/requests` | Strict JSON `{request_id, prompt, revision}`; canonical UUID, nonempty prompt at most 256 KiB UTF-8, current 64-hex revision. HTTP 201 for new operation, 200 for a recognized duplicate. Interpretation only. |
| `GET /api/projects/<id>/conversation/requests/<uuid>` | Read an existing operation, including completed/failed results. |
| `POST /api/projects/<id>/conversation/requests/<uuid>/generate` | Strict JSON `{revision}`. Claim the server-held prepared handoff once. HTTP 200; no browser intent/recipe/limit overrides. |
| `GET /api/projects/<id>/proposals/<proposal_id>/preview` | Verified immutable published PNG, `no-store`/`nosniff`. Does not regenerate or accept it. |
| `GET /api/projects/<id>/proposals/<proposal_id>/thumbnail` | Verified stored history PNG, at most 320px on its longest edge and 512 KiB, with the same guards/headers. Does not regenerate or fall back to a full PNG. |
| `POST /api/projects/<id>/conversation/selections` | Strict JSON `{action_id,proposal_id,revision,abandon_pending}`. Canonical UUID and revision, exact published proposal ID and strict boolean. Model-free local source selection; 201/new or 200/recognized duplicate. |
| `GET /api/projects/<id>/conversation/selections/<uuid>` | Read the original local action's status/outcome, without selecting again or repairing state. |

JSON bodies are at most 1 MiB, with duplicate/unknown fields and coercions
rejected. Operation DTOs contain `request_id`, `status`, `summary`,
`result_kind`, `message`, `proposal_id`, nullable `{code,message}` `error`,
`can_continue` and current `revision`. Status is `interpreting`, `prepared`,
`generating`, `completed`, `failed`, `uncertain` or terminal `abandoned`. Result kinds match the
agent's proposal/selection/question/name_confirmation/acknowledgement.
Responses contain no handoffs, raw model JSON, reasoning, credentials or paths.

### Local source selection and PNG download

`baseline` is **Current collage**, not necessarily the newest proposal.
Source selection preserves all proposals, learned names, accepted versions
and later history. A separate canonical `local_selection` event records the
navigation/task boundary; the projected `activity` entry is not a fabricated
assistant response. It can be repeated to choose a different saved proposal.

Selection eligibility is authoritative: `enabled`/`reason` cover busy or
unresolved work, `confirmation` explains which pending task would end, and
`action` identifies unresolved selection work when present. Selecting while
a question, name receipt or valid unclaimed preparation is pending requires
`abandon_pending: true` bound to the shown revision. A changed revision requires
a fresh read/confirmation. Unconfirmed proposed names are not applied;
already learned names and consumed attempts remain saved.

The same OS-held project guard serializes selection against stage claims.
Only prepared work that has never been claimed can be retired. Its original
operation becomes `abandoned`, with `can_continue: false`; an old generation
POST returns that terminal outcome without dispatch. Running/interrupted/
uncertain work cannot be canceled this way. `confirmation_required`,
`already_current`, `action_id_conflict` and `selection_unresolved` are explicit
409 errors, alongside existing stale/busy/operation errors.

Selection responses contain `{action_id,proposal_id,status,revision,message}`.
Status is `completed`, `saving` (claimed with a guard held), or `uncertain`
(uncompleted claim without that guard). Uncompleted reads may have a null
revision. A completed action identifies the source it selected at that point,
not an assertion that it is still current. Identical duplicates never append
activity or reselect, even after later changes.

Additive version-1 records under `web-selections` bind each action to its
canonical event and any retired preparation. Persisted claims block competing
mutations after partial publication; there is no age-based retry or repair.
The browser reconciles a lost response with the original action GET and a
consistent conversation read, not another POST. Invalid saved state fails
explicitly rather than repairing it. Local selection does not require `-Live`
or initialize a provider.

Download uses the existing preview GET. The browser downloads its exact PNG
bytes at the stored proposal dimensions with a safe project/proposal filename.
No acceptance, thumbnail substitution, resizing or new render is involved.

One Send automatically chains the two stage requests when generation is needed.
After refresh, **Continue generation** is required for prepared work. A lost
response must be followed by a GET, not a resubmitted prompt. A repeated UUID
with changed submission returns `request_id_conflict`; competing mutation
returns `project_busy`; unresolved prior work returns `operation_unresolved`;
stale revision/source returns `stale_revision`/`stale_preparation` (all 409).
`live_disabled` is 503, and a configured trial's other projects return
`trial_project_only` (403).

Model-stage limits remain **120s interpretation / 180s generation**, sharing
correction budgets exactly as CLI/replay. HTTP work envelopes target
**150s / 210s**, with checks before model work and before publication, including
after rendering. The browser waits **160s / 220s**, including body parsing;
ordinary JSON/download reads wait 20s, local selection POSTs 10s and creation
60s. The app-wide Functions execution
ceiling is 225s, not an increase to a model budget. The hosted 230s HTTP
load-balancer limit is not a local Core Tools limit.

These are not guarantees of forcible synchronous-render/storage cancellation.
Browser timeout/disconnection and a killed worker can leave an unknown outcome.
Read the saved result/preview. Confirmed terminal failures (`stage_failed` or
`stage_timeout`) do not auto-retry; a new explicit Send is a new potentially
paid attempt and must use existing agent recovery semantics. Names saved during
interpretation are not rolled back.
Exhausted generation-validation attempts report that no valid layout was
created within the attempt limit and the previous preview is unchanged.
The UI automatically refreshes confirmed failure state using read-only GETs;
this is not another stage attempt. If those reads fail, manual status checking
remains available without describing the known failure as an unknown outcome.

An interrupted claim or uncertain publication (`outcome_unknown`) blocks a new
paid mutation for manual evidence inspection. A claim is never made retryable
just because it is old or its process/lock disappeared. Completed agent writes
with an unrecorded application result may still show their verified current
preview while reporting uncertainty. No automatic repair, queue or retry worker
is present. Browser status observation is bounded to 225s per session, at most
one GET every 2s, then manual **Check status**.

Conversation/operation/selection/preview handlers execute in request-scoped executor
threads, not on the Functions worker's shared event loop. Each stage runs its
async model call in that thread's event loop; synchronous validation, rendering
and storage therefore do not block the shared loop servicing other requests.
This is not a detached job or queue. Project guards, stage limits and uncertain
outcome handling are unchanged; disconnecting a browser does not stop a worker
thread or roll back its work.

### Bounded single-project trials

For a separately authorized trial, configure the same absolute ledger and
project on every host restart, alongside an isolated `AI_COLLAGE_DATA_DIR`:

```powershell
.\api\start.ps1 -Live -TrialProject trial-project -CallBudgetPath C:\absolute\trial\calls.json -MaxCalls 12
```

The launcher sets process-local `AI_COLLAGE_LIVE`, `AI_COLLAGE_TRIAL_PROJECT`,
`AI_COLLAGE_CALL_BUDGET_PATH` and `AI_COLLAGE_MAX_CALLS`, clearing inherited trial
settings for an ordinary launch and restoring them on exit. The application
requires all three budget settings together and restricts live mutations to
that project. The existing `call_budget` guard reserves actual attempts in
`RequestLog.reserve`, across stages/process restarts. Limits cannot be renewed
by reopening. Keep trials single-writer and do not share their ledger with
another host/store. This example does not authorize any trial or extra calls.

### Manual Local test-project cleanup

Stop the backend before deleting an entire selected
`users\local-dev\projects\<project-id>` directory under the configured data root.
This removes its project record, conversation and any saved layouts/renders;
the project disappears from the list after refresh, and its ID can be reused.
Imported photo copies remain separately under `users\local-dev\uploads`.
Leave those copies alone unless their references have been checked; deleting a
project directory is not complete disk cleanup. Original source photos are
untouched. No deletion UI/API or garbage collector is provided.

<a id="api-only-development-blob-mode"></a>

## Development Blob mode

All existing project/conversation/request/status/generation/selection/preview
routes use authoritative Blob persistence. The existing web UI needs no separate
storage setting. CLI/replay and ordinary `.\api\start.ps1` launches remain Local.
Use a fresh namespace; there is no import or migration of prior local projects.
019c is complete after offline verification, its separately approved real-account
proof and explicit user acceptance; see [results](../planning/019c_results.md).

Use the existing development target from the
[infrastructure record](../planning/019b-initial-blob-integration.md), with
the already authorized Azure CLI identity. Explicit Blob launches supply that
recorded target and the stable **`web-dev`** namespace without manual storage
environment setup. The launcher prints the account/container/namespace and never
signs in, creates resources or changes CLI defaults:

```powershell
# Version-4 projects need a fresh namespace; keep old web-dev data untouched:
.\api\start.ps1 -StorageBackend Blob -BlobNamespace web-v4
# Unchanged launcher default, only if it contains supported metadata/heads:
.\api\start.ps1 -StorageBackend Blob
# For explicitly authorized model calls:
.\api\start.ps1 -StorageBackend Blob -Live
# Optional isolated workspace:
$trialNamespace = 'web-trial-' + [guid]::NewGuid().ToString('N')
.\api\start.ps1 -StorageBackend Blob -BlobNamespace $trialNamespace
```

Keep the chosen supported namespace for ordinary use; it does not import prior
trial/local projects. If `web-dev` contains old heads, leave it archived and keep
passing the new namespace across restarts; it is not upgraded automatically.
Use `-BlobNamespace` to reopen a different workspace or isolate a trial, retaining
the same value across restarts. The launcher deliberately ignores an inherited
`AI_COLLAGE_BLOB_NAMESPACE`, so an old trial environment does not silently replace
the stable default. `-BlobNamespace` is rejected for Local launches.

Target environment variables may be absent; conflicting account/container/
subscription values are rejected rather than redirected to another account.
Namespaces are 1-64 lowercase alphanumeric/hyphen characters, starting and
ending with an alphanumeric character; invalid overrides fail explicitly.
There is no Local fallback. Direct workers still require the explicit target and
namespace environment variables and select `AI_COLLAGE_STORAGE_BACKEND=Blob`;
missing backend means Local, blank/unknown fails.
Local launches clear inherited Blob configuration only in the worker and restore
the caller's environment on exit. Blob accepts the existing explicit `-Live`
and optional trial flags. Without `-Live`, model dispatch stays disabled, but
Blob reads/writes still access Azure. Model authentication remains separate
from storage authentication. Keep a trial's same external budget ledger and
single-writer restriction across restarts; a different root never renews calls.
`AI_COLLAGE_DATA_DIR` is not the authority for saved Blob projects. Import,
decoding and rendering use owned temporary files, not a durable local project copy.
An inherited proof ledger is never silently dropped: it still requires a valid
proof namespace selected explicitly with `-BlobNamespace` and the normal
proof-limit validation.

Authentication uses subscription-scoped `AzureCliCredential` only: no credential
chain, account key, SAS or browser credential. CLI-token process timeout is 10s;
Blob connection/read timeouts are 10s/30s. SDK retries are disabled. This does
not guarantee cancellation of a timed-out in-flight upload.
Application Blob configuration never supplies Functions host storage.

One strict **version-4 storage head** references immutable project/photos,
conversation state/events, attempts, operations/selections and proposals/PNGs/thumbnails.
Initial create is conditional; mutations hold a finite renewable 60s lease on
the head and publish with lease ID plus expected ETag. Claims/reservations
precede dispatch. Event/state, complete proposals and selection/abandonment
advance through coherent checkpoints. Different projects have independent
guards; competing writers receive 409. Lease expiry never authorizes paid replay.

Reads bind one committed head, validate digests/identities and never initialize
or repair. Historical committed objects remain so an older reader can finish.
Canonical browser revisions do not include lease renewals or attempt diagnostics.
Validated bytes are cached only within a request, up to 128 MiB.
The API reuses one read snapshot per project within that request, including
list/detail/photo preparation, rather than fetching the same head again.
Original-photo presence/size checks run once during project loading; actual
photo delivery still validates the bounded bytes, digest and decoded image.
Read snapshots are discarded on request exit and invalidated around mutations;
writer lease/ETag checks and fresh busy-state reads are unchanged.
Downloaded objects use bounded GETs with size/ETag validation from that response,
not HEAD then GET; subsequent SDK ranges are pinned to the first ETag.
Conversation JSON checks history/recipe/reference integrity without image bodies.
PNG/thumbnail GETs read only the committed target's state, event, proposal and
requested asset, validating its bytes, digest, format and dimensions.
Publication and mutation/source/acceptance paths still verify full previews.
JSON records and the head are capped at 1 MiB, originals at 25 MiB each,
encoded PNG previews at 128 MiB and thumbnails at 512 KiB.
Thumbnails are stored PNGs with a maximum edge of 320 pixels, without upscaling.
Canvas axes remain at most 4096.
Older Blob heads and Proposal records are rejected; use fresh projects and an
explicit fresh `-BlobNamespace` while preserving earlier evidence. Proposal record
version 9 requires a thumbnail descriptor; other conversation records remain 8,
project metadata is version 4 and layout format remains 3.
No backfill or legacy fallback is provided.

Known service/authentication/permission/container failures return
`storage_unavailable`/503, not an empty list or a project 404. Invalid published
state returns 409. An ambiguous head write returns `outcome_unknown`/500
and preserves its candidate objects and prior durable claims. Inspect project,
request or selection status with GET, never automatic POST retry.
An interpreting/generating claim without live ownership is uncertain and blocks
new paid work; not-found while a create might still run is not proof of rollback.
Definite pre-publication failures clean only confirmed-owned objects using their
ETags. Cleanup failures are logged without masking the original failure.
There is no general Blob deletion API or orphan collector.

### Operational JSON logging

Every adapter request emits compact JSON entry and completion events through
standard Python logging, with generated `X-Collage-Request-Id`, static route,
method, status, size and handler duration. A process-local random `worker_id`
distinguishes Python workers without recording infrastructure/account names.
Initial-load stages emit start/end records around authorization, project/
conversation scope (including storage setup/cleanup), list/detail/photo reads
and conversation worker dispatch. Stage outcomes describe normal return versus
an escaping exception; the request completion supplies the HTTP status.
Entry is recorded before authorization/storage work, but cannot observe a
request that Azure never dispatches into Python.
Errors add safe codes/classes and bounded
stack-frame/chained-error metadata, without raw exception messages or appended
multiline tracebacks. Conversation/Blob diagnostics use the same shared helper.
Async workers and lease threads retain log correlation without sharing extra
storage contexts. Payloads, prompts, images, user/project IDs, credentials,
headers and full URLs/paths are excluded from these application events.

Existing Functions handlers remain in charge; no additional SDK/exporter or
logging dependency is required. In the prepared deployment, JSON is stored
inside `AppTraces.Message`, parsed with KQL `parse_json(Message)` rather than
automatically becoming table columns. Azure's platform/request records remain
separate standard telemetry. See the [operator guide](../infra/application/README.md#coherent-logs-and-short-retention)
for restrained collection, gateway diagnostics, retention and remaining live checks.

### Lightweight local request metrics

For an explicitly agreed user-led measurement run, add an absolute local
`-MetricsPath` ending in `.jsonl`, with an existing parent directory:

```powershell
$metrics = Join-Path $env:TEMP ('collage-metrics-' + [guid]::NewGuid().ToString('N') + '.jsonl')
.\api\start.ps1 -StorageBackend Blob -MetricsPath $metrics
```

These local metrics are **off by default**, including when an old metrics environment
variable is inherited. The launcher forwards `AI_COLLAGE_METRICS_PATH` only
for this opt-in and restores the caller's setting on exit. Direct workers can
set that variable explicitly. Local mode also supports metrics without Azure.
Invalid paths or a shared call-budget/proof-ledger/inventory path fail before application
work; append failures are logged in the API terminal without masking the
application's result.

Each completed adapter request appends one version-1 JSONL record containing
a generated `request_id`, UTC timestamp, method, static route category, backend,
HTTP status, `handler_ms`, `response_bytes`, `blob_requests` and `blob_read_ms`.
`X-Collage-Metrics-Id` in the response matches that record. No request/response
bodies, prompts, image bytes, project IDs, filenames, URLs or credentials are
recorded. Requests which leave the adapter without a response have null status/
response bytes and incomplete timings; host-level rejections/CORS preflights
are not recorded.

`handler_ms` includes Python processing and the async worker-thread wait, but
excludes Functions host overhead, browser transfer and image decoding/paint.
`response_bytes` is the body length, not compressed wire traffic.
`blob_requests` counts SDK transport attempts, including failures or attempts
rejected by an existing proof guard; it is not a service billing/request budget.
`blob_read_ms` covers metadata checks, project listing and complete reads through
the last streamed chunk, including authentication and in-operation validation.
Nested reads are not double-counted. It is not pure network time and does not
include upload/lease duration. The original proof transport/limits remain intact.

Use one local Functions worker/host per log. Writes are serialized across its
request threads and appended, never truncated; sequential restarts can reuse a
log after the previous host is stopped. Prefer a fresh log for a fresh experiment.
These are lightweight diagnostics, not a statistically controlled benchmark.

For a model-free browser run, omit `-Live` and select a namespace containing
supported projects with `-BlobNamespace`. Older head/proposal versions cannot be
used for the thumbnail milestone: start a fresh namespace and separately authorize
creating its saved proposals before read-only browsing. Preserve old namespaces.
Start Vite in a second repository-root terminal
with `npm --prefix .\web run dev`, then open **http://127.0.0.1:5173**.
For a production-UI comparison, stop Vite first and use the
[local production preview](../web/README.md#local-production-ui-measurements)
on the same origin. Restart the patched API with a fresh metrics file, retaining
the agreed Blob namespace and omitting `-Live`. This does not deploy Functions
or change the storage region.
Open DevTools **Network**, keep recording enabled, filter to API traffic and
keep **Disable cache** consistent across rounds. Do not export a full HAR.
After the scope is agreed, open Projects, reopen the saved project, wait for
photos/current/history previews, view a historical collage and download its PNG.
Do not create projects, Send, Continue generation or select a different editing
source. Keep the first pass separate from a couple of repeated passes, and note
errors or conspicuous browser wait/transfer times. Share the printed local log
path and signal each round's end for offline analysis; that analysis needs no
extra Azure reads. Metrics do not impose or renew any live allowance.

### Separately approved real-account proof

Ordinary pytest never runs this proof. After **separate explicit live approval**,
from the repository root, choose a new absolute evidence directory whose parent
already exists. Set `$approvedHttpCap` and `$approvedBlobCap` to the separately
agreed integer ceilings first; there are deliberately no default live allowances:

```powershell
.\api\.venv\Scripts\python.exe -m api.verify_blob_storage --allow-azure --output-dir C:\absolute\new-proof-directory `
  --max-http-requests $approvedHttpCap --max-blob-requests $approvedBlobCap
```

Use the module invocation, not the script path. This starts its own loopback
Functions hosts and verifies listener ownership. Process ancestry also checks
creation times to reject stale parent PIDs. Before checking a listener or
stopping a process, it pins a process handle and rechecks creation time; changed
identities fail closed. Cleanup stops descendants before the launcher and
treats an already-exited owned process as successful cleanup, not a Windows
PowerShell failure exit. A dedicated entrypoint uses
four tiny generated 3:4 PNGs (at most 1 MiB together) and exactly four scripted
interpretation/generation replies for P001/P002. The small recipe subset comes
from archived `project-02`; its originals and persisted records are not uploaded
or changed. Normal handlers, validation, attempt reservation and renderer still
run. No Foundry/model credentials or model HTTP calls occur; scripted usage
remains unknown rather than fabricated billing.

The journey checks create/list/detail/originals/duplicate 409, two proposals,
history/Current collage selection and full PNG downloads. After an owned host
restart with another empty root, it compares the entire conversation, request/
action statuses, previews and original bytes again. Ordinary launches pin
`function_app.py`, not the proof entrypoint; no production fake-provider flag exists.

The fresh `proof-019c-<uuid>` namespace contains only project `proof`.
`requests.jsonl` counts every Blob send across hosts, lease calls and cleanup;
its `.limits.json` sidecar binds explicit caps to that namespace.
The transport rejects other accounts, namespaces, project keys and container
deletion before sending. Successful PUTs record key/ETag ownership in
`.objects.jsonl`, including replaced head references and retained historical
objects. Report, generated downloads/previews, ledgers and host logs stay in
the evidence directory. Ordinary operation does not use these proof ledgers.

On success, cleanup first validates an exact run-owned inventory, then deletes
the completion document before its referenced objects using captured ETags.
On uncertainty/failure, preserve the namespace and evidence; an incomplete
inventory is **not** evidence that no objects exist. Do not clear the container,
guess at cleanup or rerun without renewed approval.

### User-led web acceptance

019b is closed with its duplicate manual API test waived; see its
[historical closeout](../planning/019b_results.md#user-acceptance-and-closeout).
Its consumed allowance is not authorization for this new proof or a web trial.

019c is accepted and closed following successful user-led testing; see
[closeout](../planning/019c_results.md#user-led-web-acceptance-and-closeout).
The acceptance procedure was to exercise the actual local API/Vite UI with
Blob and explicitly authorized live models, in a separate fresh namespace:
empty Projects, upload/create, a short conversation, history/Current collage
selection and PNG download. Refresh, then restart with another empty local root,
keeping the same Blob namespace and any single-writer trial budget ledger.
Restore photos/messages/names/current source/history/previews and continue a
normal conversation step. Do not copy old local projects or regenerate previews
on reopen. Any future trial still needs agreed procedure/model limits; completed
acceptance does not authorize further service calls.

## Offline tests

All Python tests live under the checkout's `tests` directory. From the
repository root, select the environment and suite explicitly:

```powershell
# Core/application tests: existing Python environment, no Functions SDK required.
.\.venv\Scripts\python.exe -m pytest -q

# HTTP adapters, launcher and Blob adapter: API environment with both SDKs.
.\api\.venv\Scripts\python.exe -m pytest -q -c .\api\pytest.ini .\tests\api .\tests\storage\test_blob.py
```

Tests use generated photos/temp roots and block unmocked external services.
They cover multipart/JSON validation, original bytes/orientation, read-only
reopening, split stages, durable claims, failure windows, limits and
cross-process guards. Blob tests use SDK-boundary mocks, the full scripted
HTTP journey and real-SDK create/lease/ETag serialization checks with HTTP
transport replaced; no Azure account or emulator.
Proof lifecycle tests use only disposable owned loopback listeners/processes.
Launcher tests use fake Core
Tools in installed Windows PowerShell/PowerShell 7 hosts. The default root
configuration includes `tests\application` and `tests\storage\test_local.py`,
but excludes `tests\api` and SDK-dependent `tests\storage\test_blob.py`.
From the repository root, the API command must select both API and Blob adapter
tests explicitly. The API pytest configuration supplies both defaults only
when pytest is invoked from the `api` directory; do not omit the explicit paths
from the repository-root command.
Test ownership follows the source responsibility, not its execution environment.
Both environments import the same checkout source; no dependency changes are
needed for this organization.

The offline [application deployment package](../infra/application/README.md)
stages the real entry point/host config, shared `ai_collage` source, prompts
and layout guide, resolving the transitive requirements manifests for a
later Core Tools remote Linux build. It does not ship Windows venvs or rely
on the local launcher's import-path convenience. Cloud publication and
authenticated hosted verification remain separately gated; completed web Blob
persistence has completed its separately approved live proof and user acceptance;
see [019c results](../planning/019c_results.md).

## Runtime storage-probe warning

The host can report `Unable to create client for AzureWebJobsStorage` while
storage is intentionally absent; see
[Azure/azure-functions-host#11636](https://github.com/Azure/azure-functions-host/issues/11636).
Working HTTP routes do not certify every internal health probe. Do not add a
storage account/emulator or disable health monitoring to silence this warning.
