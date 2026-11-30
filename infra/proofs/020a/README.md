# 020a isolated authoring package

**Gates 1/2 accepted; gate 3 execution is in progress.** Gate 2 has explicit learning-scope
limitations recorded in the [results](../../../planning/020a_results.md).
This package is disposable,
synthetic hosting/authentication proof code, not the collage application.
The [approved brief](../../../planning/020a-hosting-and-authentication-proof.md)
defines the scope. User acceptance, actual ingress provenance, real cookies,
secretless Flex bootstrap and composed gateway behavior cannot be proven offline.
Do not promote these fixtures into the application.

## Inventory and implementation

| Files | Purpose |
| --- | --- |
| `bicep\gate1.bicep`, `host.bicep` | Subscription-scoped exact proof group; East US FC1 Python 3.12/v4, 512 MiB, max1/concurrency1, zero always-ready; private deployment container in dedicated StorageV2/LRS; Shared Key off; separate host and Easy Auth UAMIs; operator app ingress and separate SCM ingress; SCM/FTP basic auth off. |
| `bicep\auth.bicep` | Child-only Easy Auth settings, workforce tenant issuer, fixed allowed identities (including admin exception), fixed five-minute cookie, zero refresh grace, token store off, no offline_access, MI/FIC reference. Does not PUT the site/runtime/deployment. |
| `bicep\gateway.bicep` | SWA Standard in East US 2 (East US is unsupported), global Front Door Standard/generated hostname, direct Functions API/auth routing, disabled caches, 120-second origin deadline, constant protected refresh-denial rewrite. No SWA API linkage or repository-connected deployment. |
| `proof.ps1`, `Common.ps1`, `Hosting.ps1`, `Directory.ps1`, `Verification.ps1` | Separate guarded user actions, ownership/approval/stage checks, bounded management readiness, local sanitized ledger/evidence, publishing and exact explicit cleanup. No all-gates command. |
| `functions\` | HTTP-only anonymous Functions adapter relying on platform authentication; strict already-verified principal decoding, synthetic JSON, integrity-checked stdlib/static PNG, no-write POST, fixed 60-second delay independent of platform worker markers. |
| `ui\` | Standalone button-driven same-origin cookie UI; text-only output; persistent profile budgets; no automatic sign-in, polling or mutation retry. |
| `tests\`, `validate.ps1` | Offline compiler/parser, mocked lifecycle/guard tests, stdlib fixture and real installed SDK adapter tests, Node UI tests. |
| `package.json`, `package-lock.json` | Exact proof-local official SWA CLI version and reproducible dependencies; generated `node_modules` is ignored and excluded from proof-package hashes. |
| `target.example.json`, `evidence-gate*.example.json` | Invalid/unproven examples to copy into an external local proof directory; no actual account IDs or acceptance prefilled. |

No diagnostic pair is provisioned: the authored checks use ARM/Graph readback and
explicit browser observations, not Application Insights queries. Function logs
are disabled, including dependencies/live metrics; never log claims or cookies.
The host identity has only Storage Blob Data Owner at its dedicated account
(host blob containers/keys and deployment). The HTTP-only fixtures need no
queue/table, duplicate Blob Contributor, application Blob, Foundry or Graph
runtime permissions. Easy Auth has no Azure role assignments. Readback rejects
unexpected roles. No key, client secret, Key Vault or custom session system exists.
Public authenticated Storage endpoints are intentional; this is not VNet/private-endpoint proof.

## Prerequisites and offline validation

PowerShell 7, local Bicep compiler, Python 3.12 with
`azure-functions==1.26.0` for adapter tests, Node, Azure CLI and Core Tools
must already be installed. The official SWA CLI is pinned in this proof package:
after explicit tooling approval, run `npm ci --prefix .\infra\proofs\020a`.
The installed version and CLI entry-point hash are checked locally **before
gate 3 cloud preflight** and revalidated before publishing. The CLI manages
its own native publisher through its standard download/cache workflow.
Scripts do not automatically install npm dependencies or log in/register
providers/select a default subscription. A remote Linux build happens only in
the explicit gate1 Publish or finalized gate3 Functions-only repair operation.
The existing CLI wrapper's own bundled
Python interpreter is used to avoid cmd expansion of encoded Graph URLs.

From the repository root, this command is **offline only**:

```powershell
.\infra\proofs\020a\validate.ps1
# proof.ps1 with no arguments does the same offline validation.
```

Default existing paths are the local Bicep compiler
`C:\Users\nkell\.azure\bin\bicep.exe`, `api\.venv\Scripts\python.exe` and the
existing Node executable. `validate.ps1` permits explicit `-Bicep`, `-Python`,
`-Node` paths; it never repairs environments. Root `.venv` does not have the
Functions SDK; the existing API environment does. Tests simulate platform
headers; they do **not** prove ingress strips forged headers.

Validated locally: Bicep 0.49.2 (all four templates, without schema/linter
warnings), PowerShell 7.7.0, Node 24.22.3, Python 3.12.10 with installed
azure-functions 1.26.0, Core Tools 4.17.0 (`--version` only). No host was launched:
real Flex startup/storage/SCM/cookies remain execution evidence. SWA CLI was
not found locally, but this package does not depend on invoking it. A separately
approved existing native publishing-client path/hash must be supplied for gate3;
none was supplied/executed during authoring. Obtain separate tooling approval
if that client is missing. No installation or Azure command ran.
Current offline outcomes/counts are recorded in the
[results](../../../planning/020a_results.md), not inferred as live acceptance.
Publisher-failure tests verified environment clearing and no token in generated
files; their isolated scratch bundle was removed. Mock acceptance output is
test-only and creates no real manifest or accepted gate evidence.
The first read-only preflight identified two corrected local issues: the region
listing must omit `--runtime` unless requesting details, and JSON-parsed
approval/preview timestamps must not be reparsed through locale-dependent
strings. Expiry checks now normalize parsed timestamps directly to UTC.
The first deployment also confirmed that whole-module ARM outputs retain
individual type/value envelopes; gate 1 unwraps them before persisting resource
IDs and hostnames. A reviewed repair preserved the existing run and resources.
Readback compares attached-identity resource IDs case-insensitively: ARM may
return identity-map keys using `resourcegroups` rather than `resourceGroups`.
Azure's terminal `Deny Any` rule at priority 2147483647 is recognized during
ingress readback; extra allow rules still fail the exact operator-only check.
Gate 2's auth-only template has no outputs: successful deployment preserves
the existing hosting outputs and advances the stage. Output-bearing gates still
require their declared deployment outputs.

## Local target and approvals

Copy `target.example.json` to a user-owned directory **outside the repository**.
Replace every placeholder with explicit subscription, tenant, main operator
object ID, distinct existing non-admin guest object ID, public operator IPv4
CIDR (/24–/32; prefer /32), and a fresh 12-lowercase-hex slug. The group must be
exactly `ai-collage-proof-020a-<slug>`. Private/documentation IPs, GUID zeroes,
other group names and reparse-point state paths are rejected.

An enabled main CLI user already signed in to that explicit subscription/tenant
must match `mainUserId`. Guest must be enabled, have userType Guest and no
directory administration role. No duplicate main object is created; no guest
Azure/directory roles are assigned. Names are deterministic within this run.
Existing groups/objects are never adopted, even if their names match.

Set these local variables yourself (these examples are not an execution script):

```powershell
$proof = '.\infra\proofs\020a\proof.ps1'
$target = 'C:\Users\YOUR_USER\collage-proof-020a\your-target.json'
$group = 'ai-collage-proof-020a-YOUR12HEXSLUG'
& $proof -Action Init -TargetFile $target
```

Init creates only the external manifest and lock. The manifest binds the target,
package hash, unique run ID, exact prospective/owned inventories, approved local
directory IDs, run ledger, counters, approvals and accepted evidence. No
cookies/claim headers/tokens/secrets/invitation URLs are stored. Transient ARM
configuration/parameters are external too. Only proof IDs/booleans enter REST
body files, which are deleted; secret-bearing settings are rejected before any
merge file is written. Failed operations are recorded without raw error output.
Run only one lifecycle command at a time; the external file lock enforces it.

Every gate needs its own offline acknowledgement:

```powershell
& $proof -Action Approve -Gate 1 -TargetFile $target `
  -Acknowledgement $group -CostAcknowledgement 'USD10/24h-reviewed'
```

This acknowledges the proposed **USD10 incremental / 24-hour review**, not a
cloud hard cap or authority to exceed it. Refresh East US/account prices
yourself during the explicit preflight review. Front Door idle charges,
build/storage/traffic/probes and retained resources count. Approvals expire in
24 hours; no automatic extension/deletion. Review retain/teardown after each gate.

All cloud reads, including preflight/what-if/live checks, require `-Cloud` and
this gate's approval. All mutations also require `-Apply` and the **exact**
`-Acknowledgement $group`. Omitted switches fail before a cloud call. Preflight
and accepted prior evidence are prerequisites, not default-success fallbacks.
Actions cannot replay an earlier gate into later runtime/auth configuration.
Accepted evidence is immutable. Package changes after Init stop that run;
do not reset/rewrite an existing manifest to regain allowances or bypass gates.
After reviewing a changed package, use the explicit **offline** repair:

```powershell
& $proof -Action ReviewPackage -Gate 2 -TargetFile $target `
  -PreviousPackageHash 'EXACT_PREVIOUS_64_HEX_HASH' -Acknowledgement $group
```

Use the current stage, not a future gate. This snapshots the original manifest,
updates only the current package binding/approval, invalidates stale preview/
publisher review, and preserves accepted evidence, counters and expiry.
It refuses `-Cloud`/`-Apply` and does not authorize another gate.

## Gate 1 — separately user-triggered hosting/publishing

Execute **one command at a time**, inspect the result, then decide the next step.
No automatic sequence/continuation is provided.

```powershell
& $proof -Action Preflight -Gate 1 -TargetFile $target -Cloud
& $proof -Action Preview -Gate 1 -TargetFile $target -Cloud
& $proof -Action Apply -Gate 1 -TargetFile $target -Cloud -Apply -Acknowledgement $group
& $proof -Action Publish -Gate 1 -TargetFile $target -Cloud -Apply -Acknowledgement $group
& $proof -Action Readback -Gate 1 -TargetFile $target -Cloud
& $proof -Action Verify -Gate 1 -TargetFile $target -Cloud
```

Preflight explicitly reads providers, effective permissions, Flex region/runtime
offerings and ownership; it does not grant permissions/register providers.
What-if must contain only the exact proof inventory, without deletes/unsupported
changes. For child-only gates2/3, exact already-owned omitted resources may be
reported as Ignore, separately from the current declared inventory; unfamiliar
ignored IDs, ignored/missing declared resources, and undeclared changes stop.
Apply needs a fresh preview (30 minutes). The prospective inventory is
recorded before mutation so partial deployment is not orphaned. Management
deployment readiness has at most 30 reads / 600 seconds. No readiness fixture
retry is automatic. A deadline failure is unknown/failed, not success; inspect
actual state explicitly before any corrective repeat.

Readback requires actual max1, 512 MiB/concurrency1/no always-ready, managed
identity deployment/host storage, exact roles and separate ingress/basic-auth
policies. A platform refusal/inflated max default is failure, not permission to
increase compute. Flex platform-manages the host version: no deprecated
`FUNCTIONS_EXTENSION_VERSION` or `ftpsState` is set or required. Review the actual
running Functions host version in user-visible host/portal metadata, then
explicitly record it using `Readback -FunctionsHostVersion 'ACTUAL_4.x_VERSION'`
with the same target/cloud switches. Core Tools version and app-setting values
are not host evidence. Omitted metadata remains pending; every gate acceptance
requires that reviewed v4 record and observed `functionsHostMajor: 4`.
Verify spends three of the gate1 20 requests: constant health,
and absent-identity rejection on identity/data. Private routes do not fabricate
principals. Health is operator-IP-restricted but constant/identity-free.

Separately trigger a **second Publish**, **Restart**, **Readback** and **Verify**
using the same switches. Gate1 acceptance requires both publishing successes
and restart, not merely a deployment output. Remote publishing must use the
existing CLI user with basic auth disabled; key/profile fallback is failure.

Copy `evidence-gate1.example.json` externally. Insert manifest runId/packageHash
and change criteria to `passed` **only after** reviewing actual observations,
including charges/retention. Then explicitly accept:

```powershell
& $proof -Action Accept -Gate 1 -TargetFile $target `
  -EvidenceFile 'C:\Users\YOUR_USER\collage-proof-020a\gate1-evidence.json' -Acknowledgement $group
```

Accept is local and starts no cloud work. Missing/failed/unproven criteria stop
gate2. No SWA/Front Door resources exist in gate1.

## Gate 2 — secretless direct restricted Easy Auth

First accept gate1, then explicitly Approve gate2 (same review phrase and group).
Run these as individually authorized commands:

```powershell
& $proof -Action Preflight -Gate 2 -TargetFile $target -Cloud
& $proof -Action ConfigureEntra -Gate 2 -TargetFile $target -Cloud -Apply -Acknowledgement $group
& $proof -Action Preview -Gate 2 -TargetFile $target -Cloud
& $proof -Action Apply -Gate 2 -TargetFile $target -Cloud -Apply -Acknowledgement $group
& $proof -Action Readback -Gate 2 -TargetFile $target -Cloud
& $proof -Action Verify -Gate 2 -TargetFile $target -Cloud
```

ConfigureEntra creates only the proof-named workforce registration, assignment-
required service principal, FIC trusting the dedicated Easy Auth UAMI
(`issuer = tenant/v2.0`, `subject = UAMI principal object ID`,
`audience = api://AzureADTokenExchange`), and the two approved assignments.
No Microsoft Graph API permissions, client secret, key/certificate or temporary
bootstrap is used. The web registration enables ID-token issuance for Easy Auth's
`code id_token` hybrid login, while access-token issuance remains disabled.
Gateway callback replacement retains these flags; readback rejects disabled
ID-token issuance or enabled access-token issuance.
Readback verifies the FIC and absence of app credentials.
Apply merges `OVERRIDE_USE_MI_FIC_ASSERTION_CLIENTID` with existing runtime/
deployment settings, then applies only the auth child. Global Administrators'
assignment exception is also restricted by platform allowed identities and
backend tid/oid allowlist. Actual secretless bootstrap on Flex remains a live
criterion; failure must not silently fall back to an ID-token-only implicit
flow or a secret. Inspect only the login redirect's response type/mode when
confirming the flow; do not retain its full URL, nonce, cookies or tokens.
Identity aliases must be unique/unambiguous; legitimate repeated unrelated
roles/groups are accepted without exposing raw claims in fixture responses.

An existing guest is required and never deleted. If redemption must be resent,
`InviteGuest -Gate 2 -GuestEmail <explicit-developer-controlled-address> -Cloud
-Apply -Acknowledgement $group` sends/reset-redempts **only the confirmed guest
object ID**. It rejects Emma-like addresses and unexpected invitation identity;
does not persist invitation URLs/email. Provisioning/confirming a brand-new
guest before Init is a separately user-controlled directory action, not hidden
discovery/adoption or a bulk invitation. Never elevate the guest.

### Direct browser checks (no cookie export)

The [gate 2 closeout](../../../planning/020a_results.md) records the actual main/
guest login, fixtures, cookie attributes, native cross-origin 403 and observed
expiry. Do not repeat the historical exhaustive checklist to unlock gate 3.
Schema **2** preserves `unadmitted403`, `logout`, `restart`, `expiryRemoval`
as `not-tested` and `refreshBounded` as `pending-gate3`. Required demonstrated
criteria must still be `passed`. Configured 300 seconds is separate from the
observed expiry times; no exact cutoff, removal or restart pass is manufactured.
Copy/fill `evidence-gate2.example.json` externally and explicitly `Accept -Gate 2`
under the user's accepted limited scope. This is local and starts no gateway
deployment.

## Gate 3 — gateway, final ingress and browser proof

Requires accepted gate2 evidence and a separate gate3 Approve.

```powershell
& $proof -Action Preflight -Gate 3 -TargetFile $target -Cloud
& $proof -Action Preview -Gate 3 -TargetFile $target -Cloud
& $proof -Action Apply -Gate 3 -TargetFile $target -Cloud -Apply -Acknowledgement $group
& $proof -Action Publish -Gate 3 -TargetFile $target -Cloud -Apply -Acknowledgement $group
& $proof -Action Finalize -Gate 3 -TargetFile $target -Cloud -Apply -Acknowledgement $group
& $proof -Action Readback -Gate 3 -TargetFile $target -Cloud
& $proof -Action Verify -Gate 3 -TargetFile $target -Cloud
```

Publish generates a static bundle/config externally: SWA service-tag networking,
required exact FDID, allowed gateway forwarded host, no cache, no SPA fallback
or SWA API linkage. No API/auth/missing asset is rewritten to successful HTML.
The SWA publishing token is retrieved only in this explicit operation, put into
`SWA_CLI_DEPLOYMENT_TOKEN` process environment, inherited
by the publishing process (not command arguments/files/keychain), then **cleared
even on failure**. Raw stdout/stderr are suppressed. A failed publisher reports
only a bounded diagnostic tail with the publishing token, URLs and opaque values
redacted; other external operations retain full output suppression.
The adapter runs the pinned official CLI's standard
`swa deploy <bundle> --env production --swa-config-location <bundle> --no-use-keychain`
command via its installed Node entry point. There is no interactive login,
preview environment, global CLI or custom native-client environment adapter.
Missing/mismatched local CLI stops before cloud discovery. Preflight binds
its path/version/hash and Node executable to the run/package; later operations
revalidate those inputs before token retrieval. The standard CLI may obtain
its native publisher during this explicitly approved Publish operation.
Logging settings are restored; credentials are always cleared.

Finalize changes callback to **gateway only**, removes obsolete direct callback,
uses Easy Auth Standard forwarded-proxy handling, sets exact HTTPS Origin,
and changes app ingress to `AzureFrontDoor.Backend` **AND exact FDID**, default
deny, with **no operator app-IP exception**. SCM keeps its separate operator
policy/basic-auth-off publishing path. No API traffic uses SWA's 45-second proxy.
The static shell is public but origin-restricted; all fixture routes (including
health) are Easy Auth protected. Both origins have one origin/no probe settings;
no public health-probe exception exists. Effective probe settings must be absent
in readback, otherwise stop for compatibility review rather than exempt health.

### Short browser walkthrough

For a separately approved Functions fixture repair after gateway finalization,
review the changed package using `ReviewPackage` as above, then run
`Publish -Gate 3 -FunctionsOnly -Cloud -Apply -Acknowledgement $group` with the
same explicit target. This retains the current-stage approval, account,
ownership, applied-gate and preflight guards; it does not replay gate1,
publish the static UI or change ingress/authentication settings. Follow it
with gate3 Readback before a browser retest. Existing evidence and all request
reservations remain consumed; no automatic retry or acceptance is implied.

The delay fixture sleeps for the full 60 seconds and returns synthetic JSON
with `waitSeconds: 60` and the authenticated owner. It no longer requires a
worker marker: two-worker experiments are excluded. For a minimal diagnostic
or retest, reserve one sign-in and one delay globally, sign in at the gateway
root, then navigate directly to `/api/proof/delay` once. The browser displays
the synthetic JSON or error without DevTools; no core-check run is required.
Native navigation is counted in the shared operator ledger, not the UI counter.
Do not refresh/retry or reuse this as two-worker evidence.

Finish deployment/readback/Verify **before** inviting the user to sign in.
These are distinct commands, not permission to launch the whole gate. If a
503 recurs, record it and use only the already-approved bounded 503 handling;
do not begin a new forensic matrix or silently retry browser POSTs.

Use the generated gateway root in isolated main/guest browser profiles.
Private windows of one browser can share cookies; a new window alone is not
an identity isolation control.

| Pass | Explicit actions | Planned allowance |
| --- | --- | --- |
| Main | Sign in; Core checks; native image/download; Logout while active; immediately Check signed out. | 1 sign-in, 13 API |
| Guest | Sign in; Core checks; native image/download; one Delay; one canonical Refresh; local cross-origin form; wait until the displayed expiry-check time, then Check expiry without another login/logout. | 1 sign-in, 15 API including 1 delay and 1 refresh |

Core checks run at most seven sequential requests: identity, synthetic data,
harmless same-origin JSON POST, PNG, download, missing API, missing static asset.
They stop at the first unexpected result, compare owners, bound JSON to 16 KiB
and PNG to 64 KiB, check real status/type/no-store/attachment headers and record
byte sizes/timings. Missing routes must be 404, never successful HTML fallback.
Native buttons separately demonstrate actual browser delivery and each cost
two requests including their identity precheck. The shared PNG is synthetic,
not evidence of real per-user photo isolation.

Publish also generates external `browser-cross-origin.html`, **outside** the
static bundle. Open this local file in the authenticated guest browser profile
and click once. Its script only disables template/hosted/double submission;
it makes no requests and reads no credentials. Require actual HTTP 403, not
401/415. Easy Auth may reject before Python without `origin_rejected` JSON;
record the boundary result without claiming a traced rejecting layer.

The safe HTTP rows survive same-tab login/logout navigation in sessionStorage;
private identities/bodies/cookies/tokens do not. Private UI clears on page
hide/show, access loss, logout and the conservative five-minute display deadline.
Copy the safe observations after each pass; confirm the main/guest identities
while visible without exporting them. The expiry action requires a preceding
successful core check and 305 seconds without another login/logout: logout's
401 cannot count as expiry. Check signed out immediately after the active-session
logout; its precheck prevents an already-expired session masquerading as logout.
Delay/refresh are one attempt per profile/run, including failures. No polling,
hidden sign-in, header editing, renewal or retry loop is installed.

Verify spends five gate3 requests for gateway unauthenticated/valid forged
principal checks and copied-FDID/forwarded-host/principal attempts at **both
direct origins**; both direct hosts must be 403. It does not spend scarce refresh
attempts on unauthenticated 401s or claim cookie-based CSRF/expiry success.
The two browser passes plan 28 API requests, two sign-ins, one refresh and one
delay. Reserve them before dispatch, counting the delay's API request only once.
Incidental browser duplicates or separately authorized recovery consume further
allowance; the operator ledger, not these planned totals, remains authoritative.

### Refresh/expiry compatibility: must be tested live

Public AFD documentation supports an **Equal UrlPath condition** transformed by
UrlDecode/Lowercase, exact canonical/trailing-slash refresh values, followed by
URLRewrite `/` → `/api/proof/refresh-denied`, preserveUnmatchedPath false,
origin-group override to Functions and cacheConfiguration null. SourcePattern
is prefix-based, **not** an exact/regex rewrite: the transformed exact condition
is the match guard. A single root `/*` route has **no originPath replacement**.
The refresh rule runs first/Stop; the next normalized `/api`/`/.auth` prefix
condition overrides the origin to Functions **without rewriting ordinary
paths**. Thus `/api/proof/data` and `/.auth/login/aad/callback` retain their full
paths; other static paths go to SWA. A final header-only no-store rule cannot
reset that origin selection. Rewrites do not re-run route selection.
The denial fixture is protected and returns 403/no-store, with no renewal.

**Composed live compatibility remains pending**, not an unfinished code stub:
actual root-context path forwarding, ingress URI normalization/encoded variants,
Easy Auth callback/authorization/cookie behavior and refresh rewriting must
be observed together. In particular double/layered encoding is not established
by one UrlDecode condition. If any accepted origin refresh alias reaches
Easy Auth and renews beyond original expiry, record incompatibility and stop;
do not add WAF/new services/custom sessions or declare bounded renewal proven.
No offline model of these transforms establishes actual gateway enforcement.

The reduced scope tests one canonical `/.auth/refresh` denial while signed in,
then actual private-access expiry. It does **not** establish exhaustive alias
normalization, immediate assignment revocation or restart/session survival.
No removal exercise or DevTools-encoded refresh matrix is required.

### Single-worker duration and acceptance

Reserve at most four delayed calls **globally**, including failed/cancelled ones.
Click Delay explicitly: 60 seconds, app deadline90, origin120, client150.
No duration/query loops, downstream work or detached server activity.

Two-worker experiments are **skipped**. `ScaleTwo` and `ObserveScale` reject
locally, even with cloud/mutation switches. Keep max1; actual readback must
confirm it. No scale-out success is claimed.

Gate 3 evidence schema **2** requires `twoWorkers: skipped`, and
`assignmentRemovalFreshSignin`, `refreshAliases`, `restart: not-tested`.
Required gateway/forwarding/ingress/cache/native-delivery/CSRF/delay/logout/
expiry/canonical-refresh criteria still must pass. Acceptance requires actual
Apply/Readback/Verify, finalized ingress, latest max1 readback, delay >=60,
observed 403/refresh denial/expiry and no retained private UI. Use the external
gate 3 example; failed composition is a change/stop outcome, not a pass.
The final go/change/stop decision and real-app integration remain separately
approved by the user.

## Request ledger / browser limitations

Automated requests are consumed/persisted **before** dispatch: gate1≤20,
gate2≤30, gate3≤60; transport failures/repeats count. No automatic fixture retry.
Management readiness≤30 reads/600s per operation, not an infinite poll.
At most two simultaneous fixture requests; no generator/benchmark.

Human totals are API≤80, sign-in≤12, refresh≤8, delays≤4 across all gates and
profiles/devices. Reserve from the external authoritative ledger **before**
any browser/navigation/DevTools request, including failed/cancelled ones:

```powershell
& $proof -Action HumanReserve -Gate 3 -TargetFile $target -Kind api -Count 2 -Acknowledgement $group
& $proof -Action HumanReserve -Gate 3 -TargetFile $target -Kind signin -Count 1 -Acknowledgement $group
& $proof -Action HumanReserve -Gate 3 -TargetFile $target -Kind refresh -Count 1 -Acknowledgement $group
# refresh also consumes API: reserve its API request separately.
& $proof -Action HumanReserve -Gate 3 -TargetFile $target -Kind delay -Count 1 -Acknowledgement $group
# delay reservation includes its one human API request; do not reserve it twice.
```

Replace Gate3 with the **current** gate. Profile UI localStorage counters persist
across reload; Web Locks prevent same-profile tab races. This **cannot** enforce
totals across separate profiles/devices, DevTools/native navigation or automatic
browser behavior. The explicit shared reservation ledger and operator coordination
are authoritative; never clear storage/reinitialize to replenish caps.
Only synthetic fixture requests count toward API; redirects/static assets are
separate. The browser may issue an incidental duplicate native request; account
for it rather than assuming clicks equal billed requests. Native prechecks count.
Do not use unauthorized request retries, background tab polling or concurrent
operator scripts. Budget exhaustion stops; it does not expand billing limits.

## Explicit teardown / partial failures

After a retain/teardown decision, use any already-approved gate's number for
cleanup (the examples use gate3 only if approved):

```powershell
& $proof -Action PreviewTeardown -Gate 3 -TargetFile $target -Cloud
& $proof -Action DirectoryCleanup -Gate 3 -TargetFile $target -Cloud -Apply -Acknowledgement $group
& $proof -Action Teardown -Gate 3 -TargetFile $target -Cloud -Apply -Acknowledgement $group
& $proof -Action PreviewTeardown -Gate 3 -TargetFile $target -Cloud
```

Fresh preview (30 minutes) and exact group confirmation are mandatory.
Live full group inventory must contain only manifest-owned resources; top-level
ownership tags/run ID must match. Never adopt/remove unrelated resources or
delete by prefix/subscription. Group delete is asynchronous; only subsequent
explicit readback records absence. Failure remains partial/unknown, not silent
success; retained resources/charges remain until verified deletion.

Directory cleanup is separate, exact registration/SP/FIC/assignment IDs and
ownership verified; unexpected credentials/assignments/FICs stop it. Partial
app-only/app-plus-SP creation inventories are supported: not-yet-created keys
do not block cleanup, but any unrecorded SP/FIC/assignment blocks **all** deletes.
SP enumeration uses the exact owned app ID, never name adoption. Every
inventory is verified before the first mutation. Partial
progress is recorded for a separately triggered corrective retry, not silently
continued. Existing/invited guest tenant objects are **always preserved**.
All dev/Foundry resources, original photos, local/Blob application projects,
archives and staging/history/branches remain untouched. No auto cleanup or
all-gates workflow exists.

## Schema/compatibility sources

Public documentation consulted during authoring (not deployment evidence):

- [Flex managed identities sample](https://github.com/Azure/azure-quickstart-templates/tree/master/quickstarts/microsoft.web/function-app-flex-managed-identities)
  — runtime/deployment identities; its older max40/memory defaults are deliberately not copied.
- [Easy Auth MI assertion](https://learn.microsoft.com/en-us/azure/app-service/configure-authentication-provider-aad#use-a-managed-identity-instead-of-a-secret)
  and [authsettingsV2 ARM schema](https://learn.microsoft.com/en-us/azure/templates/microsoft.web/2022-03-01/sites/config-authsettingsv2).
- [Flex app-setting deprecations](https://learn.microsoft.com/en-us/azure/azure-functions/functions-app-settings#flex-consumption-plan-deprecations)
  — host version is platform-managed; unsupported FTP site properties are omitted.
- [AFD actions](https://learn.microsoft.com/en-us/azure/frontdoor/front-door-rules-engine-actions),
  [rewrite prefix/originPath semantics](https://learn.microsoft.com/en-us/azure/frontdoor/front-door-url-rewrite),
  [rule resource schema](https://learn.microsoft.com/en-us/azure/templates/microsoft.cdn/2024-09-01/profiles/rulesets/rules).
- [SWA manual AFD integration](https://learn.microsoft.com/en-us/azure/static-web-apps/front-door-manual),
  [SWA process token/no-keychain publishing](https://learn.microsoft.com/en-us/azure/static-web-apps/static-web-apps-cli-deploy),
  [native deployment-client environment inputs](https://github.com/Azure/static-web-apps-cli/blob/main/src/cli/commands/deploy/deploy.ts),
  [CLI automatic download behavior avoided here](https://github.com/Azure/static-web-apps-cli/blob/main/src/core/deploy-client.ts),
  [single-origin probes](https://learn.microsoft.com/en-us/azure/frontdoor/health-probes).

Remaining composed live checks: no-probe effective settings, gateway-only
callback/forwarding, SWA publishing, protected native delivery/no-cache,
negative ingress headers, canonical refresh denial, logout/expiry and the
single 60-second request. Two-worker, restart, removal and exhaustive refresh
experiments are excluded, not successful. Offline checks do not authorize
cloud execution or establish those composed live outcomes.
