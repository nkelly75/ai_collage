# 020b: Application authentication and ownership results

**Status:** **Complete and closed with explicit user acceptance on 2026-12-01.**
Application integration was implemented offline on `nkelly/web-deploy`,
followed by the user's successful model-free local smoke check. This closes
the agreed 020b scope, not hosted authentication or live model acceptance.
The [brief](020b-application-authentication-and-ownership.md) owns scope and
acceptance; the [API guide](../api/README.md#local-and-hosted-authentication)
owns the exact implemented configuration contract.

## Implemented boundaries

- [Admission](../api/access.py) requires explicit Local/Hosted execution,
  bounded unambiguous Easy Auth identity parsing, configured tenant/object
  allowlist and exact mutation Origin before storage/model work. Header parsing
  is not authentication; real trusted ingress remains a deployment requirement.
- [Request factories](../api/storage_config.py) pass an immutable owner context
  through project preparation, stores and Blob sessions. Full domain-separated
  SHA-256 owner keys partition records, imported originals, lists, locks, leases,
  operations, history, selections, previews and thumbnails. Another owner's
  namespace is never searched to explain a missing resource.
- [Project metadata](../ai_collage/engine/models.py) and
  [Blob heads](../ai_collage/storage/blob.py) use **version 4**, with saved-owner
  validation. **Layout format stays 3**; conversation/proposal versions,
  deterministic geometry/rendering and immutable publication are unchanged.
  Older data is rejected, not modified or migrated.
- Hosted Blob/Foundry select only the designated managed identity, without
  developer credentials or fallback. The existing model endpoint/deployment,
  prompts, stage limits, accounting and claim/recovery behavior are retained.
  Local CLI/model/development Blob credentials retain their prior behavior.
- [Session UI](../web/src/Session.tsx) admits before private mounting, distinguishes
  expiry/admission/configuration failures and uses fixed Easy Auth navigation.
  Hosted requests/assets use one origin and cookie session; opaque expected-
  identity guards reject account mismatches without selecting an owner.
  Central access loss clears private state/dialogs/drafts/files, revokes URLs,
  aborts requests/polling and discards late responses. No browser persistence,
  automatic renewal, mutation replay or server-cancellation claim is added.
- Logout warns only for unfinished work. Reopened unresolved work requires
  manual **Check status**, then explicit continuation if appropriate. Local
  remains sign-in-free. Vite defaults production to Hosted, supports explicit
  Local preview and rejects invalid/cross-origin Hosted configuration.

## Offline evidence

Existing installed environments were used without dependency changes.
Network/credentials were blocked or replaced with existing scripted/fake seams;
no Azure, Entra, Blob or Foundry service calls were made.

| Check | Result |
|---|---|
| Core Python suite: `.\.venv\Scripts\python.exe -m pytest -q --tb=short` | 739 passed. |
| API/launcher/fake Blob: `.\api\.venv\Scripts\python.exe -m pytest -c .\api\pytest.ini tests\api tests\storage\test_blob.py -q --tb=short` | 335 passed. |
| Final Blob/admission checks: `.\api\.venv\Scripts\python.exe -m pytest -c .\api\pytest.ini tests\storage\test_blob.py tests\api\test_access.py -q --tb=short` | 155 passed, including the final photo-scope and strict head-version guards. |
| UI: `npm --prefix .\web run typecheck`, `run lint`, `test -- --reporter=dot` | Typecheck/lint passed; 100 tests passed across 5 files. |
| Default production `npm --prefix .\web run build` | Hosted bundle built successfully. |
| Production configuration matrix | Explicit Local plus loopback API built; default Hosted built; invalid mode and Hosted cross-origin API base both rejected during build. |

Focused additions cover absent/malformed/ambiguous/oversized identity, foreign
tenant/unlisted administrator, configuration failures, all private route guards,
unsafe-method Origin checks, allowlist removal and account mismatch. Explicit
managed-identity selection is checked for both storage and model paths without
token dispatch; Local provider behavior is preserved.

Two owners create the same project ID with different originals in one fake Blob
container/namespace. Their histories, operations, request/action IDs, Current
collage, full PNGs, thumbnails and leases remain independent. Missing foreign
IDs return normal not-found; a third owner lists nothing. Wrong-owner publication,
copied heads/metadata and unsupported project/head versions fail without
rewriting archive data. Existing suites retain immutable publication, durable
claims, duplicate-dispatch prevention, stage budgets and deterministic workflows.

UI additions exercise public bootstrap, safe empty/HTML 401/403 handling,
non-authentication 403 distinction, account-bound native asset URLs, image-failure
session checks, stale responses, upload cleanup, interpretation/generation/
selection expiry, dialog removal, conditional logout/cancellation and manual
prepared-work recovery without an automatic POST.

Initial regression failures were outdated injected factory signatures after
adding explicit access/provider context; those call sites were updated. New
test-harness failures were corrected using the existing offline asyncio wakeup
fixture and stable browser UUIDs. No dependency installation or service retry
was used to resolve them.

## User-led local smoke

On 2026-12-01 the user reported: "The simple smoke test went smoothly locally.
No chat messages or interaction with the model at this stage."
This satisfies the agreed local integration smoke gate, not live model or
hosted authentication acceptance. No additional service use is authorized.

The user subsequently confirmed there was nothing remaining in 020b and
explicitly accepted the phase on 2026-12-01. No agreed 020b work remains.

The supplied procedure is retained below for reference, not as a request to
repeat the check. It uses existing environments, two PowerShell terminals at
the repository root, and a fresh root:

```powershell
# Terminal 1; keep this environment value for the restart step
$env:AI_COLLAGE_DATA_DIR = Join-Path (Get-Location).Path ('.collage-data-web-020b-' + [guid]::NewGuid().ToString('N'))
.\api\start.ps1 -StorageBackend Local
```

```powershell
# Terminal 2
npm --prefix .\web run dev
```

Open **http://127.0.0.1:5173**. Create a fresh project with 2-6 photos, confirm
originals display without sign-in, reopen from Projects and refresh. Model work
must remain disabled. Stop/restart the API in Terminal 1 with the same
`AI_COLLAGE_DATA_DIR`, then reopen again. Do not add `-Live` or Blob mode for
this check. Stop both servers with Ctrl+C afterward.

## Limits and 020c handoff

No Git writes, deployment/provisioning/discovery/what-if, live service use,
proof-020a edits, resource cleanup, original-photo edits or archive migration
were performed. Small 019 proof adapter call sites were kept consistent with
the current request factory; no historical proof evidence was changed.

020c still owns permanent Entra registration/assignment/consent, trusted
principal provenance and direct-origin/gateway restrictions, service identity
permissions, actual SWA/SPA/image/error routing and fixed eight-hour session/
refresh/removal enforcement. Main/non-admin guest model-free application
isolation must be accepted there, not inferred from these fakes.
Hosted model dispatch and pilot acceptance remain separately bounded 020d work.
No new resources or broader trials are authorized by this record.

## Authorized afterthoughts: guests and coherent logging

After accepting the original 020b scope and receiving the 020c checkpoint-1
package, the user explicitly authorized guest-array support and coherent
structured logging as **020b afterthoughts**. A follow-up decision included
offline Application Insights/Log Analytics/Front Door declarations now, with
a four-day retention target where supported. This implementation is prepared
for review; the original acceptance is not sign-off on these additions.
No cloud execution is authorized by this extension.

### Implemented changes

- `prod.json` now has `guestUserIds`, still containing only the established
  guest, plus the unchanged main ID. Empty/multiple-guest arrays are supported;
  malformed, duplicate or main-colliding IDs are rejected. Directory assignment,
  optional individual identity consent, Easy Auth, backend admission and
  readback consistently use the full list. Temporary removal must explicitly
  name one configured guest and preserve others; normal calls restore the
  configured list. No invitation or additional live grant was made.
- The standard-library-only `ai_collage.diagnostics` helper emits compact JSON
  application events through existing handlers. API error/completion events
  share a generated `X-Collage-Request-Id`; async workers and lease threads retain
  correlation, with no inherited storage contexts in lease work. Error classes,
  bounded frames/chained classes and numeric upstream status replace raw
  exception messages/multiline tracebacks, including conversation/Blob failures.
  No prompts, photos, user/project IDs, full paths/URLs, headers, credentials
  or bodies are included in these application events. Optional local JSONL
  measurement files and their existing schema/header remain separate.
- Offline Bicep adds workspace-based Application Insights and Log Analytics,
  host-identity ingestion with component-scoped Monitoring Metrics Publisher,
  disabled local authentication, and Front Door access-only diagnostics with
  client-IP/whole-request-URI scrubbing. No Python telemetry SDK, collector,
  WAF, health-log stream, live metrics, dependency/performance-counter collection
  or tight ingestion cap was introduced. Functions retains application events
  and request results; Azure platform records remain their normal schemas.
- Four days is a **table** analytics/total-retention target. The workspace
  bootstraps at 30 days; `retention.ps1` updates/read-backs only present
  allowlisted tables after ingestion materializes them. Missing required
  tables/unsupported settings stop explicitly, without table creation,
  longer-retention fallback, purge or retry. New telemetry tables need a
  recheck. Azure's retention-lowering grace means this is not immediate
  physical erasure, nor does it reduce ingestion charges.

The [operator guide](../infra/application/README.md#coherent-logs-and-short-retention)
contains the KQL `parse_json(AppTraces.Message)` example, identity/resource
inventory, post-ingestion retention commands and remaining deployed checks.
Architecture, API guidance and the 020c brief/handoff now describe these
implemented preparations without treating them as hosted evidence.

### Offline verification and limits

The final offline API, Blob, application-workflow and infrastructure regression
run passed **451 tests**, with **one unrelated native process-cleanup test
deselected**, in 395.38 seconds. Focused additions cover malformed/empty/multiple
guest configurations, individual consent and targeted removal/restoration,
single-record safe JSON errors, concurrent worker/lease correlation isolation,
monitoring-binding/scrubbing readback failures, and existing-table-only
analytics/total retention updates.

Application PowerShell scripts parse and the updated Bicep compiles locally
with `--no-restore`. The real Hosted UI/Functions package was rebuilt at:

`infra\application\.artifacts\build-67044cba979841149fd0bdd2faa54d74`

With sockets blocked, that actual staged package indexes all 12 routes, reads
packaged model instructions/field guide, imports its own shared diagnostics
module, and emits a single parsable JSON completion record. No remote Linux
dependency installation, upload, new tooling installation or model call occurred.

An initial broader run exposed an unrelated existing Windows proof-process
cleanup failure: `test_proof_checks_listener_ownership_and_stops_only_its_processes`
attempted to stop an unrelated desktop process and Windows denied access.
That native process-tree test was excluded from the safe rerun and its proof
code was left unchanged at that point; the separately authorized focused fix
below supersedes that exclusion. Five initial infrastructure failures were caused by
running readback against an older in-memory fake while the scrubbing fixture
was being updated; the final run uses the matching fixture.

Actual telemetry ingestion/managed-identity authentication, JSON parsing in
Log Analytics, effective gateway scrubbing and table retention remain explicit
020c deployment checks. Original phase acceptance, model budgets, layout/project
contracts, deterministic rendering, photos and archived data are unchanged.
No Git writes, Azure/Entra requests, deployments, resource changes or accepted
020a proof edits were performed.

## Focused follow-up: Windows process ownership

The user subsequently authorized a surgical ownership fix and only narrowly
relevant tests, not another full regression run.

The local 019c proof helper now rejects descendant records older than their
claimed parent, excluding stale PID-reuse branches. Before accepting a listener
or stopping a process, it opens/pins the process handle and compares creation
time with the checked snapshot, accounting for CIM microsecond precision.
Identity changes fail closed. Descendants stop before the launcher; handles
are disposed afterward. No broader privileges or process-name termination
were introduced.

Focused native testing also confirmed that Windows PowerShell can return
exit 1 after an intentionally handled `NoProcessFound` race when a launcher
exits after its child. The script now explicitly exits successfully only
after the action completes; other errors still terminate unsuccessfully.
This additional issue does not establish the exact cause of the earlier
unrelated-desktop-process misidentification.

Final focused command:

```powershell
.\api\.venv\Scripts\python.exe -m pytest -c .\api\pytest.ini tests\api\test_blob_proof.py -q --tb=short -k process
```

**7 passed, 21 deselected in 12.17 seconds.** This includes six mocked cases
covering stale ancestry, valid descendants/listeners, identity replacement
before termination/listener acceptance, microsecond precision and an
already-exited launcher, plus the original real owned-loopback/process test.
The previously failing test is no longer excluded by a workaround.
The full suite was deliberately not rerun. No cloud requests, model calls,
resource changes, dependency installation or Git writes occurred; the user's
previous staging remains untouched.
