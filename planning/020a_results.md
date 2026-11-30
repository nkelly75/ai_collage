# 020a: Authoring and proof results

**Status:** Gate 1 is user-accepted and recorded in the execution manifest.
On 2026-11-30 the user also accepted gate 2 as a bounded learning result with
the limitations below, rather than continuing the exhaustive browser checklist.
Gate 3 has not run; 020a and real-application deployment are not complete.
The user will commit gate 2 progress before further offline gate 3 preparation.
Two-worker experiments are explicitly excluded.

See the [brief](020a-hosting-and-authentication-proof.md),
[020 parent](020-authentication-and-deployment.md) and
[living design](../auth-deploy.md) for scope and approval boundaries.

## Gate 2 closeout: user-accepted learning result

After discussing the time spent on the proof, the user agreed to close gate 2
with transparent limitations and requested this documentation before their
commit. This accepts the observed direct-host authentication arrangement,
not unperformed tests, final gateway compatibility or production readiness.
Earlier sections retain the original failures, interim status and accounting.

### What was established

| Area | Evidence and conclusion |
|---|---|
| Secretless authentication | Entra/Easy Auth configuration and live readback use the dedicated managed identity and federated credential, without a client secret/certificate bootstrap. Browser login works with that configuration. |
| Actual login flow | A credential-free redirect inspection established `code id_token` / `form_post`. Enabling ID-token issuance repaired the observed AADSTS700054 failure; access-token issuance remains disabled. This was not a switch to implicit-only authentication. |
| Main and non-admin guest | Both signed in successfully with the expected tenant/object identity and stable, distinct proof owners. Main and guest have principal-specific `openid profile email` consent; no tenant-wide consent, downstream Graph data scope or guest role elevation was added. |
| Anonymous and forged requests | The bounded live sequence returned platform 401 for anonymous health/identity and forged main-principal headers without credentials. Initial 503s and retries are preserved, not hidden. |
| Cookie attributes | The main cookie was observed as Secure, HttpOnly, SameSite=None, path `/`, with browser expiry Session. Browser Session expiry is not a measured server lifetime. |
| Authenticated fixtures | Guest data and same-origin acknowledgement POST returned 200/application/json/no-store with the expected synthetic content and guest owner. Main native PNG displayed; the ordinary download returned 200/image/png/no-store and produced `020a-synthetic.png`. |
| Cross-origin denial | After a fresh matching guest sign-in, the local native form POST produced Brave's HTTP ERROR 403. The Python `origin_rejected` JSON was not observed. Earlier Easy Auth rejection is consistent with Microsoft's documented CSRF protection, but the rejecting layer was not directly traced. |
| Session expiry | Private GETs returned 401 at observed starts 346 seconds (guest) and 560 seconds (main) after their identity pages loaded. This is sufficient expiry evidence for the agreed learning scope, not an exact 300-second cutoff measurement. |

The existing offline Origin test covers absent, null, foreign HTTPS,
trailing-slash and HTTP Origin values. It complements the live native 403;
the two edited-Origin browser requests were not performed and are not passed.
The synthetic PNG is shared: these observations establish authenticated
delivery, not isolation of real users' photos or projects.

### Accepted limitations

No specific gate 2 security failure was identified, but the following were
not established live: clean logout, authenticated session survival across
restart, guest-assignment removal/fresh sign-in rejection, an exact expiry
boundary, and the omitted native-asset headers/sizes.
Assignment-required admission and the five-minute fixed cookie are configured
and read back; configuration is not relabelled as a removal/expiry experiment.
Removing an app assignment need not revoke an existing cookie immediately.
The intended policy permits it only until its original expiry, without
indefinite renewal; composed gateway refresh enforcement remains unproven.

The user accepted these gaps rather than authorizing more gate 2 browser
forensics. A simple logout and basic refresh/expiry observations belong in
the reduced gate 3 walkthrough. The elaborate assignment-removal exercise,
exhaustive refresh-alias matrix and restart/session-survival experiment are
not blocking requirements for this learning proof. Do not claim their
outcomes or an exhaustive refresh-normalization guarantee.

### Commit boundary and remaining preparation

This is documentation of user acceptance, not a fabricated strict-checker pass.
The existing execution manifest still has only gate 1 formally accepted:
the authored acceptance checker requires observations that were not performed.
After the user's commit, offline gate 3 preparation must align the checker
and evidence examples with the approved limited scope before any gate 3
execution. Missing observations must remain explicitly unproven.
No code/checker change, manifest advancement, deployment, restart, assignment
mutation or Git write was performed for this documentation closeout.

The user requested reusable/temporary test UI code under
`infra\proofs\020a`, not hidden session-only helpers. Existing proof UI should
be improved before sign-in, with safe visible statuses/timings/headers and a
grouped walkthrough rather than DevTools header editing. Two-worker
experiments are skipped; retain maximum 1 and do not claim observed scale-out.
Gate 3 preparation follows the commit; cloud execution remains separately
approved.

Current shared reservations are sign-in **7/12**, human API **19/80**,
refresh **0/8**, delay **0/4**. Automated usage is gate 1 **12/20**, gate 2
**7/30**, gate 3 **0/60**; failed/unused reservations are not refunded.
The latest reviewed package binding remains
`FED11261BB4A2ADF526E1F3317E21DC835677CD4CACD6E2DDED3FA1C8460885C`.
No new cloud/billing query was made. The existing review window still ends
**2026-12-01 11:29 UTC**; acceptance does not extend retention or authorize
automatic teardown. The guest account, assignment and consent remain in place.

## Authorization and preservation

The user authorized the authoring pass described in 020a and explicitly said
not to start the user-triggered deployment gates. This covers the isolated
automation, synthetic Functions/UI, focused offline verification and related
documentation, not cloud discovery, what-if, publishing or live tests.

No installations, Git writes, real application-data changes, Foundry calls or
development deployment changes are included. East US, initial 512 MiB Flex
instances and the three sequential gates remain the specified proof direction.
The real application and archived photos/projects are outside the proof.

## Offline environment and verification

Existing tools were inspected locally without Azure commands:

| Tool | Observed environment |
|---|---|
| Bicep | Existing standalone compiler, version 0.49.2. No installation or CLI-managed download. |
| Python adapter environment | Existing `api\.venv` Python 3.12.10 imports `azure.functions`; root `.venv` does not. No environment changes. |
| Node | 24.22.3; no npm installation. |
| PowerShell | 7.7.0. |

The isolated [package](../infra/proofs/020a/README.md) contains 30 files:
Bicep resources for all three gates, guarded PowerShell lifecycle/Entra/
publishing/cleanup actions, synthetic Functions and native-cookie static UI,
external target/evidence examples, focused tests and an offline-only default
entry point. The package README owns exact commands and prerequisites.

The final independent run of
`.\infra\proofs\020a\validate.ps1` passed:

| Offline check | Result |
|---|---|
| PowerShell parsing | 9 files passed. |
| Mocked guards/publisher | 69 checks passed. |
| Mocked lifecycle regressions | 46 checks passed. |
| Bicep | All 4 templates compiled without warnings. |
| Compiled-template forwarding model | 28 checks passed. |
| Python fixtures/installed Functions adapter | 18 tests passed. |
| Node helpers/actual UI module | 11 tests passed. |

Mocked preflight, deployment and acceptance messages are test output only.
They executed no Azure/Entra command and created no real accepted gate evidence.
Generated compiler/test scratch was removed; no local host was launched.

Corrective verification covered full API/callback path preservation under the
root Front Door route, exact refresh-denial routing, missing later-stage output
keys, legitimate multi-valued role/group claims versus ambiguous identities,
expired/cancelled native UI continuations, partial directory cleanup, and
owned resources omitted by child-only deployments. Deprecated Flex settings
are not manually set; v4 host verification requires an explicit observed
runtime version during live readback. Gate 3 requires a locally hash-checked
publishing client before cloud preflight and rechecks that prerequisite before
provisioning/publishing.

Local compilation/tests cannot establish
Azure resource support, platform header trust, cookie behavior or a successful
deployed user journey.

No native `StaticSitesClient.exe` was supplied or installed. Its explicit
existing path and approved SHA256 are required before gate 3; missing tooling
requires separate approval, not an automatic download. This keeps the SWA
deployment token in the explicitly invoked publishing process environment,
with clearing checked on success/failure, rather than invoking SWA CLI's
implicit client-download path.

The pre-authoring staging fingerprint remained unchanged:
`C9AA67DC505804B19C87667E0093E274AE372C180CFB2ECD7EC3EDDDF2C8727F`
(SHA256 of the UTF-8 `git ls-files --stage | Out-String -Width 4096` output).
Only the isolated proof package and directly related design/status documents
were changed; the existing staged content was not rewritten.

## Live gates and accounting

| Gate | Execution / acceptance |
|---|---|
| 1: Functions hosting/storage/publishing | Executed and user-accepted with bounded-backoff/cost limitations; acceptance persisted. |
| 2: Secretless Easy Auth/admission | Executed and user-accepted as the limited learning result above. Strict manifest acceptance awaits offline checker/evidence alignment after the user's commit. |
| 3: Front Door/SWA/browser | Not executed. Reduced preparation follows the commit; two-worker experiments excluded. |

Cloud fixture requests, sign-ins, refresh attempts, delayed invocations and
deployments executed by the original offline authoring pass: **zero**.
That pass created no proof resources; separately approved later live work is
recorded below and in the current closeout accounting above.
The proposed spending/retention boundaries are not an enforced cloud hard cap
or permission to deploy.

## Gate 1 read-only preflight observations

On 2026-11-30 the user approved gate 1 only through preflight, confirmed the
current Azure subscription/tenant/operator, accepted the proposed
`ai-collage-proof-020a-7c9e2a4f80b1` group and acknowledged the USD10/24-hour
review boundary. The user's ISP IPv4 was confirmed as the operator /32.
Account/identity/IP details are kept in the external session evidence, not
repeated here.

| Read-only observation | Result |
|---|---|
| Azure sign-in and operator identity | Enabled subscription and signed-in Graph identity confirmed. |
| Proposed proof group | Does not exist; nothing adopted or created. |
| Microsoft.Web / Storage / ManagedIdentity | All registered; no provider registration performed. |
| Gate 1 effective subscription permissions | Required deployment, what-if, group, role-assignment, Functions, identity and storage actions observed; no permissions granted. |
| East US Flex / Python 3.12 | Advertised as available. |
| Python 3.12 Flex sizing | Advertised 512/2048/4096 MiB and a lowest maximum-instance count of 1. Actual deployed sizing remains unverified. |

The authored region query initially failed CLI argument validation locally:
`--runtime` requires `--show-details`. The corrected query omits `--runtime`;
the separate East US Python-runtime query establishes Python availability.
The script and focused mocked regression were corrected; all 69 guard checks
passed offline. No environment, Azure configuration or staging was changed.

During the initial checks the user had not selected a non-admin guest.
`Read-Target` requires that identity even for gate 1, so the initial observations
were obtained through explicit, subscription-pinned read-only CLI commands;
they are not a fabricated successful script run or gate acceptance.
External evidence: session artifact `files\020a-gate1-preflight.json`.

The user subsequently created and accepted a personal Microsoft guest, supplied
its object ID, and requested retention for later real-web-UI authentication
trials before Emma. Read-only Graph validation confirmed Guest, enabled,
accepted and no directory administration roles. The agent did not create,
invite, change or elevate this user; existing proof cleanup preserves it.

The first guarded attempt then failed locally before any cloud calls: automatic
JSON date parsing followed by culture-dependent re-parsing turned a December 1
approval expiry into January 12 on the en-IE machine. Shared UTC conversion now
handles both parsed DateTime and invariant ISO strings for approval, deployment
preview and teardown-preview expiry. The complete offline suite passed with
71 guard checks; the other recorded suite counts are unchanged.

The failed manifest was preserved untouched. With no resources, previews,
fixture consumption or accepted gates in that attempt, a fresh external
manifest for the corrected package was initialized without resetting the old
one. The confirmed subscription/tenant/operator/guest/IP and proposed group
were retained. Guarded `Init`, local budget `Approve`, then read-only
`Preflight -Gate 1 -Cloud` completed successfully; only Preflight appears among
its cloud actions. The manifest still has stage 0, zero owned resources,
zero previews, zero accepted gates and all fixture/human counters zero.

Active external target: `files\020a-target-7c9e2a4f80b1-r2.json`.
Active state: `files\020a-run-7c9e2a4f80b1-r2\manifest.json`.
Safe completion evidence: `files\020a-gate1-guarded-preflight.json`.
No preview, deployment, publishing, fixture request, sign-in, refresh or delay
was performed. No later gate or cloud mutation is authorized.
The user's newly staged snapshot was preserved; the CLI correction and this
timestamp repair/tests/status record are additional unstaged changes.

## Gate 1 deployment and output-decoding blocker

The user separately authorized gate 1 deployment on 2026-11-30. The current
external run's guarded Preview showed twelve creates, confined to the exact
proof group. Apply succeeded and advanced the manifest to stage 1, creating
the Functions app/FC1 plan, dedicated storage, two user-assigned identities,
host Blob Owner assignment and related child configuration.

The first Readback stopped locally with `Resource outside proof boundary`.
Actual ARM output shows that `gate1.bicep`'s `hosting.outputs` object contains
individual `{ type, value }` descriptors; the script treated gate 1 entries
as already-unwrapped values. Consequently `appId` was a descriptor, not a
resource-ID string. This is a local output-handling defect, not evidence that
Azure rejected Flex, managed identities or the chosen scale settings.

No publish, restart, fixture request, Entra change or later gate was performed.
The deployed resources remain in `ai-collage-proof-020a-7c9e2a4f80b1`; they are
owned by the existing run and must not be adopted/reset through a new manifest.
The package and original live manifest are preserved. A code repair changes
the package hash, so resuming requires explicit review of that transition,
preserving owned IDs, deployment history and all allowances; do not bypass the
package-change guard or silently mark readback successful.

Safe external evidence: `files\020a-gate1-deployment.json`.
The guest remains retained and untouched. Resources now require explicit
retention/teardown review under the existing 24-hour boundary; no teardown
was requested or performed. Actual hosting/storage charges are not measured.

## Reviewed repairs, first publishing and live verification

The user explicitly approved the targeted parser repair, reviewed manifest
update and continuation of gate 1. After the output repair, actual ARM readback
also exposed case-sensitive identity-map lookup and an unmodeled terminal
`Deny Any` rule. The repairs normalize only these documented/observed response
representations; they do not change resource size, roles or ingress policies.
Extra allow rules still fail the exact ingress check.

Each reviewed package transition verified live ownership, locked the same
manifest, preserved a snapshot and saved atomically. Run identity, target,
owned IDs, failed/successful history, counters and original expiry were kept;
no new run, resource adoption, budget reset or retention extension occurred.
The final offline suite passed: 9 PowerShell parses, 71 guard checks, 50
lifecycle checks, 28 compiled-template forwarding checks, 4 Bicep compilations,
18 Python and 11 Node tests.

Live Readback then passed: Python 3.12, 512 MiB, max1/concurrency1, no
always-ready instances, identity-backed host/deployment storage, Shared Key
disabled, host Blob Owner only, no Easy Auth roles, basic publishing auth off,
and separate operator-only app/SCM ingress. Actual Functions host v4 metadata
remains pending; no version was inferred from Core Tools or app settings.

The first explicit Core Tools remote Linux publish succeeded using the current
Entra CLI identity with basic publishing auth disabled.

| First live fixture check | Observed result |
|---|---|
| Health | 200, expected constant JSON, 29 bytes, no-store, 549 ms. |
| Identity without principal | 401 JSON, 29 bytes, no-store, 394 ms. |
| Data without principal | Platform 503, text/html, 27 bytes, no no-store, 60,298 ms. Not the required 401 JSON. |

Verify therefore failed. All three dispatched requests consumed the gate 1
allowance (3/20). No automatic fixture retry, second publish, restart,
size increase or later gate was performed.

Read-only platform diagnostics reported the site as Running with the intended
configuration. Twenty one-minute samples showed a highest average memory of
450.29 MiB and highest average CPU of 0.75 percent. These are averages, not peak
memory or proof of an out-of-memory failure; the 503 cause remains unproven.
No diagnostic resources, logging changes or secret-bearing dumps were created.
Safe external evidence: `files\020a-gate1-publishing.json`.

The next corrective test needs an explicit trigger/review. A controlled
republish/restart and three-request verification at the same size can test
repeatability within the remaining allowance; do not silently retry or change
to 2048 MiB. Gate 1 remains open, with user acceptance, host-version evidence,
republish/restart behavior and actual retention/charges review outstanding.

## User-approved single data-only retry

Before republishing, the user asked whether a simple retry could distinguish a
temporary startup delay from a persistent failure, then explicitly authorized
one data-only request without republish, restart or configuration changes.
The session-only one-time script reused the package's target, package-hash,
stage, approval-expiry, account, ownership, lock and counted-fixture guards.
It refuses repeats and does not modify the reviewed package.

The request returned the expected 401, application/json, 29 bytes, no-store,
in 2,210 ms. Total gate 1 automated usage is now 4/20. Safe external evidence:
`files\020a-gate1-data-retry.json`; the original publishing/503 evidence remains
unchanged. The live manifest records this as `DataOnlyRetry`, not a successful
full `Verify`.

The earlier 503 was not reproduced in this request. This supports a transient
failure but does not establish startup delay, memory exhaustion or any other
specific cause. No further retry, republish, restart, size change, retention
extension, guest change or later gate was performed. Gate 1 remains open:
full verification, actual host-v4 evidence, republish/restart behavior,
retention/charges review and explicit user acceptance remain outstanding.

## User-approved republish, restart, host and cost/retention review

The user authorized the first three remaining gate 1 steps: repeatability,
actual runtime evidence and cost/retention review. Gate acceptance and gate 2
execution were not authorized.

The unchanged fixture's second Entra-authenticated remote Linux publish and
the explicit host restart succeeded. Subsequent Readback passed the original
512 MiB, max1/concurrency1, zero always-ready, managed-identity storage,
role and separate operator-only app/SCM ingress checks.

| Post-restart fixture check | Observed result |
|---|---|
| Health | 200, expected constant JSON, 29 bytes, no-store, 574 ms. |
| Identity without principal | Platform 503, text/html, 27 bytes, no no-store, 60,278 ms. Not the required 401 JSON. |
| Data without principal | Not dispatched: Verify stopped at the identity failure. |

This Verify consumed two requests, bringing gate 1 usage to 6/20, not 7/20.
No further fixture retry, publish, restart, size increase or configuration
change followed. The earlier data-only retry remains a genuine successful
observation, but it does not establish reliable post-restart behavior.
The repeated 503 is on identity this time; no particular root cause is proven.

A separately bounded Entra-authenticated management read of
`hostruntime/admin/host/status` returned Running and actual host version
`4.1055.300.26527`. No master key, publishing profile or token value was
requested/persisted. The manifest records `HostRuntimeObservation` with the
actual management source; it does not fabricate user-reviewed runtime evidence
or accept a gate. The version can be reviewed with the remaining gate evidence.

The exact proof resource group's Cost Management query returned no usage rows
and no further page for the current run date. This is not a measured zero cost:
[billing ingestion is delayed](https://learn.microsoft.com/en-us/azure/cost-management-billing/costs/understand-cost-mgt-data#cost-and-usage-data-updates-and-retention).
Actual accrued charges and compliance with the USD10 review ceiling are not
yet established. No billing permissions, budgets or monitoring resources
were changed.

Retain the five owned proof resources for potential gate 2 reuse within the
existing review window, ending **2026-12-01 10:26 UTC**. Gate 2 builds on this
stack; retention does not grant gate 2 execution, acceptance, an open-ended
extension or automatic deletion. No teardown or guest change was performed.

Safe external evidence: `files\020a-gate1-republish-restart-review.json` and
`files\020a-gate1-host-and-cost-review.json`. Earlier evidence is unchanged;
run identity, package hash, owned inventory, history and original expiry remain
preserved. Further corrective testing needs a separate reviewed trigger.

## User-approved identity-only retry and readiness inspection

The user requested one manual retry of the endpoint that failed after restart,
and raised deployment completion/readiness as a possible explanation.
The one-time session script reused the existing target, package-hash, stage,
expiry, account, ownership, lock and counted-fixture guards.

Identity returned the expected 401, application/json, 29 bytes, no-store,
in 2,103 ms without deployment changes. Gate 1 usage is now 7/20.
Safe external evidence: `files\020a-gate1-identity-retry.json`. The manifest
records `IdentityOnlyRetry`; neither failed full Verify was overwritten or
recorded as successful. No other fixture request, wait/retry loop, restart,
publish, size increase, acceptance or later gate followed.

Both manual retries have recovered after earlier platform 503s, supporting
a transient startup/stabilization hypothesis without establishing its cause.
Read-only inspection of [the HTTP adapter](../infra/proofs/020a/functions/function_app.py)
and [fixture handler](../infra/proofs/020a/functions/fixtures.py) confirms that
health, identity and data use the same `proof/{fixture}` function and shared
handler. Missing identity is rejected immediately without a downstream service
call. The observed HTML 503 is not the fixture's own rejection response shape.
A successful health invocation therefore shows a working request path at that
moment, not that every subsequent platform dispatch is stable.

A bounded post-deploy/restart stabilization check or explicit wait followed by
full verification is a candidate for reviewed follow-up, not an implemented
policy or authorization to retry automatically. Preserve initial failures,
count every request within the remaining allowance, and stop on exhaustion or
unexpected responses rather than hiding an unreliable deployment. No package
change or manifest hash transition was made.

## User-approved simple bounded stabilization sequence

The user requested a simple bounded sequence with sensible backoff rather than
further investigation of the transient failures. This explicitly approved
503-only retries within this gate 1 run; it does not authorize unattended
execution, retries for other statuses, authenticated retries or later gates.

The session-only runner keeps the reviewed package unchanged and invokes its
existing full `Verify-Gate` checks. It wraps only the single-request transport:
at most three attempts per endpoint, waiting 10 then 20 seconds only after
HTTP 503. Transport errors, unexpected non-503 responses and exhausted attempts
still fail. Every dispatch uses the original counter/evidence transport.
The sequence is limited to nine fixture requests and 600 seconds; the same
run, ownership, approval expiry and 20-request cap remain enforced.
Five focused offline cases checked recovery, exact backoff/attempt cap,
non-503 handling, transport failure and the overall deadline before execution.

| Check | Initial response | Approved retry |
|---|---|---|
| Health | Expected constant 200 JSON, no-store, 1,913 ms. | Not needed. |
| Identity without principal | Platform 503 after 60,297 ms. | After 10 seconds: expected 401 JSON, 29 bytes, no-store, 355 ms. |
| Data without principal | Platform 503 after 60,282 ms. | After 10 seconds: expected 401 JSON, 29 bytes, no-store, 363 ms. |

The complete verification passed under this explicitly approved stabilization
policy in 143,443 ms. Five requests were dispatched, bringing gate 1 usage to
12/20; the second backoff/third attempt was not needed. Initial 503s and earlier
failed verification records remain intact. The successful manifest `Verify`
record explicitly identifies the session-only bounded-stabilization mode and
both backoffs; it is not presented as first-attempt or default-script success.

Safe external evidence: `files\020a-gate1-bounded-verify.json`.
Runner and offline cases are retained as session artifacts, not a new package
entry point or an implicit future retry policy. No package/hash transition,
deployment/configuration change, publish, restart, allowance reset, retention
extension, user acceptance or later gate occurred.

The bounded sequence establishes the expected endpoint behavior with the
approved backoff, not the root cause of the platform 503s or production
readiness. User review/acceptance must retain that limitation, the observed
actual host-v4 metadata and the delayed-charge/retention caveat. Gate 2 remains
separately triggered after gate 1 acceptance.

## Gate 1 user acceptance

On 2026-11-30 the user accepted gate 1 after the bounded verification handoff.
No additional blocker was identified for this isolated hosting gate. Acceptance
retains the recorded first-attempt 503s and explicit bounded-backoff policy,
the unproven failure cause, delayed billing data and existing retention window;
it does not claim first-attempt reliability or production capacity.

The user's review of the previously disclosed actual host metadata was recorded
locally, retaining its original management observation. The existing guarded
`Accept -Gate 1` action then validated and persisted the six gate criteria and
observed Functions host major 4 for the same run/package. No guard, successful
operation requirement or package hash was bypassed, and no new cloud query or
fixture request was dispatched.

Accepted external evidence: `files\020a-gate1-accepted-evidence.json`.
The existing manifest stores its SHA256 and acceptance timestamp; all earlier
failed/passed observations remain preserved. Final gate 1 fixture usage remains
12/20. User staging is unchanged; no Git writes occurred.

Retain the owned hosting stack for potential gate 2 reuse under the existing
review deadline, **2026-12-01 10:26 UTC**. No extension, teardown, guest change,
Entra mutation or later-gate execution was authorized or performed. Gate 2
requires a separate explicit user trigger; 020a remains open.

## Gate 2 setup and outputless-deployment blocker

The user authorized automation up to ready to sign in, with modest extra
running time if near billing limits. The existing USD10 review guardrail was
retained; gate 2's normal 24-hour approval expires
**2026-12-01 11:29 UTC**. No open-ended spending increase was inferred.

Guarded gate 2 Preflight and ConfigureEntra succeeded. Only the proof-named
registration, assignment-required service principal, federated credential and
two approved app assignments were created. The accepted existing guest was
not reinvited, reset, deleted or elevated; no client secret was created.

Preview proposed only the existing proof app's authsettingsV2 child change,
with five owned parent resources omitted by this child-only template.
The actual Azure deployment succeeded, but script Apply then failed locally:
`auth.bicep` has no outputs, while shared ingestion assumed an ARM `outputs`
property. At that point the manifest remained stage 1 with gate 1 acceptance intact;
the actual deployment must not be reset/adopted through a new run or replayed
merely to repair bookkeeping.

The focused code correction preserves hosting outputs for outputless gate 2
and retains strict output handling for output-bearing gates. Four regressions
cover stage advancement, preview consumption, preserved hosting outputs and
missing-output rejection in gate 1. Full offline validation passed: 9
PowerShell parses, 71 guards, 54 lifecycle checks, 28 forwarding checks,
4 Bicep compilations, 18 Python and 11 Node tests. No dependency installation
was needed.

At that point the live manifest had not been rebound to the corrected package.
Continuation required an explicit narrow reviewed transition, verifying the existing
deployment/ownership and preserving gate 1 acceptance, history, counters and
approval expiry. No readback/fixture/sign-in success is fabricated.
Gate 2 fixture usage was 0/30; no browser sign-in or later gate had run.
External evidence: `files\020a-gate2-outputless-deployment.json`.

The user's new commit `a9764f4` is preserved. This correction and status update
are unstaged; no Git writes were performed.

## Gate 2 repaired and ready for browser sign-in

The user approved the narrow outputless-deployment repair and continuation.
The one-time repair verified the existing successful Azure auth deployment,
exact parameters, owned inventory and effective gate 2 settings before binding
the corrected package and recording the recovered Apply. It did not redeploy,
rewrite accepted gate 1 evidence, reset counters or extend the approval expiry.
The original failed Apply and pre-repair manifest snapshot remain preserved.
Normal guarded Readback then passed at stage 2.

Initial anonymous verification returned health 401 in 2,189 ms, then identity
HTML 503 after 60,332 ms; the forged-header check was not dispatched.
The user separately approved the same simple 503-only bounded backoff for all
three existing gate 2 checks: at most three attempts per check, 10 then 20
seconds between attempts, nine additional requests and 600 seconds maximum.
Five focused offline cases passed before the live sequence.

| Check | Initial response | Approved retry |
|---|---|---|
| Anonymous health | Expected platform 401, 2,118 ms. | Not needed. |
| Anonymous identity | Platform HTML 503 after 60,352 ms. | After 10 seconds: expected platform 401, 519 ms. |
| Identity with forged main-principal headers, no credentials | Platform HTML 503 after 60,309 ms. | After 10 seconds: expected platform 401, 434 ms. |

The full existing Verify passed under the explicitly identified stabilization
mode, consuming five requests in 143,986 ms. Gate 2 usage is now 7/30.
Both observed 503s and the earlier failed Verify remain recorded. No
authenticated request, login, refresh, restart, configuration change or
later-gate execution occurred in this sequence.

Safe external evidence: `files\020a-gate2-bounded-verify.json` and
`files\020a-gate2-ready-to-sign-in.json`. The current package is SHA256
`499CC26C44344B5A2843BA103FC003428227173FFA6981758E0B1B265B47D7C7`.
Gate 1 acceptance retains its original package binding; only gate 1 is accepted.
The gate 2 review deadline remains **2026-12-01 11:29 UTC**.

Automated setup is ready for user-led browser checks on the direct Functions
hostname. Actual secretless login/callback, cookie attributes, authenticated
fixtures, guest admission, logout, restart and original expiry/removal behavior
are still unproven. Gate 2 acceptance and gate 3 remain separate user decisions.
No dependency installation or Git write was needed.

## First main-account browser sign-in: registration/flow mismatch

After the user requested the walkthrough, one sign-in and one identity fixture
request were reserved through the normal HumanReserve action. The user opened
the proof sign-in page in a private session. The callback returned 401 with
`unsupported_response_type` / `AADSTS700054`: ID token issuance is not enabled
for the application. The reported provider error timestamp is
2026-11-30 11:45:55 UTC. The identity fixture was not reached; the unused API
reservation is not refunded under the existing ledger rules.

The authored directory registration explicitly disables ID token and access
token issuance; gateway finalization repeats those settings. This explains the
reported ID-token permission mismatch, but the error alone does not show the
complete requested response type. Confirm the actual flow before correcting it:
do not silently enable an ID-token-only implicit flow and claim the managed
identity's secretless code exchange has been proven.

This is a deterministic configuration failure, not the recurring platform 503.
Do not retry it with backoff. No registration/settings mutation, new sign-in,
guest test or gate acceptance followed. Focused repair and a counted browser
retry require user review. Safe external evidence:
`files\020a-gate2-first-main-signin.json`; no raw cookies, tokens, claims,
callback query or sign-in trace/correlation identifiers were stored.

## User-approved hybrid-login correction

The user approved focused repair and one guided browser retry. A single
credential-free login redirect inspection, without following the redirect,
confirmed `response_type=code id_token` and `response_mode=form_post`, the
expected proof client and direct callback. This consumed one further shared
sign-in allowance (2/12 total); no credentials were sent and no redirect URL,
nonce, cookies or tokens were retained. Thus the observed flow was already
hybrid, not ID-token-only implicit.

The registration's ID-token issuance flag was changed to true; access-token
issuance remains false. Authoring now creates those settings, gate 3 callback
replacement preserves them, and effective readback rejects the original
disabled-ID-token configuration or enabled access-token issuance. Five focused
regressions cover creation, gateway preservation and readback acceptance/
rejection. Full offline validation passed: 9 PowerShell parses, 71 guards,
59 lifecycle checks, 28 forwarding checks, 4 Bicep compilations, 18 Python
and 11 Node tests. No dependencies were installed.

The one-time live repair verified the exact owned registration, service
principal, FIC and assignments before and after its single Graph PATCH.
Live readback passed with unchanged runtime/storage, managed identity,
five-minute cookie, token store off and admission restrictions. No resource
deployment, app restart, secret creation, guest/account change or fixture
request was needed. The reviewed manifest transition retains accepted gate 1
evidence, every earlier failure, counters, stage 2 and the original gate 2
approval expiry.

Current package SHA256:
`C5A50BF7D6A746EA9406D63CD742839488E029D3DDCB06519F8F4D9E27336F41`.
Safe evidence: `files\020a-gate2-login-flow-before.json`,
`files\020a-gate2-hybrid-login-repair.json` and the preserved
`manifest.before-gate2-hybrid-login-repair.json`.
The first successful main-account login is still pending its counted user
retry; configuration readback is not browser acceptance or proof of completed
secretless token exchange.

## First post-repair browser attempt: guest selected, admin approval required

The approved browser retry used one further sign-in and one identity-request
reservation (shared totals: sign-in 3/12, human API 2/80 reserved). The user
reported a "Need admin approval" screen and believes the private browser reused
the earlier guest login without presenting an account chooser. Main-account
authentication, identity output and cookie behavior have not been established.

Resolve browser-session isolation before another counted main-account attempt:
private windows in the same browser can share an existing sign-in session.
The admin-approval prompt is a separate consent observation, not proof that
changing browser accounts will remove it. Do not grant consent, add API
permissions or change tenant consent policy without reviewing the request.
No further browser attempt, permission grant or cloud configuration change
was made in response to this observation.

## Isolated main-account browser sign-in succeeded

The user confirmed a fresh isolated main-account attempt, accepted the
"Permissions requested" prompt themselves, and reached the identity fixture.
Its returned tenant/object identity matches the approved main account and its
owner matches the deterministic proof owner key. No raw principal headers,
cookies or tokens were supplied or stored. The consent screen's exact scopes
and any tenant-wide consent selection have not been reviewed; do not infer
guest consent or broader permission approval from this main-account result.

Shared reservations are now sign-in 4/12 and human API 3/80; these include
failed attempts and the credential-free flow inspection. Main login/callback
has succeeded, but cookie attributes, authenticated fixtures, guest behavior,
logout, restart and bounded expiry/removal remain unproven. No gate acceptance
or later-gate execution follows automatically.

## Main-account cookie attributes

The user inspected the proof-domain AppServiceAuthSession cookie in Brave
(Chromium). Path is `/`, Secure and HttpOnly are checked, SameSite is None,
and browser expiry is Session. No cookie value was supplied or stored.
These attributes are observed passes; Session is not a measured five-minute
server lifetime. Original server expiry still needs an actual timed access
check rather than copying 300 seconds from configuration into acceptance.

## Main data request after the session window

The next single reserved authenticated data request returned 401. A local-only
browser Resource Timing inspection showed that it began 560 seconds after the
identity page loaded. No diagnostic network request or cookie export was needed.
This is consistent with session expiry, not evidence of a data-handler failure;
it does not establish the precise five-minute cutoff.

Human API reservations are now 4/80. The user approved one fresh main-account
sign-in followed by grouped data/image/download checks to avoid consuming the
short session in intervening chat exchanges. Those checks remain pending.

## Grouped main-account data, image and download observations

The user completed the fresh main sign-in and reported the expected identity
and stable owner. Data contained the synthetic-only label/items and matching
owner. The native image returned 200/image/png and displayed a small blue
shape. The normal link downloaded `020a-synthetic.png`, returning
200/image/png/no-store. No cookie/token URL or cookie export was used.

Data content-type/no-store, image no-store/exact payload size and download
Content-Disposition still need explicit header observations; do not infer
these checks from source constants or the image's visual size. Cookie expiry,
CSRF, guest behavior, logout and restart remain pending.
Shared reservations are now sign-in 5/12 and human API 8/80.

## POST expired; retained-log and guest-consent preparation

The separately reserved POST returned 401 after the user reported running out
of session time. No successful action/CSRF result is claimed. The user could
not recover the earlier missing headers because Preserve log was not enabled.
Those header/size criteria remain unverified, not assumed correct.
Human API reservations are now 9/80; sign-in remains 5/12.

The next short pass must enable Preserve log before sign-in, issue its requests
first and inspect retained headers afterward. The user subsequently confirmed
that Brave offers Edit and Resend for the action request. This permits actual
missing/wrong-Origin checks without new tooling, but an expired session would
give 401 rather than establish the required 403 CSRF rejection.

Read-only inspection of this proof app's existing consent found exactly the
standard `openid`, `profile`, `email` scopes, consentType Principal for the
main account only. No declared resource permissions or downstream Graph API
scopes were added. Guest consent is not present, consistent with the earlier
admin-approval screen. No new sign-in or permission grant was made during
inspection. Safe evidence: `files\020a-gate2-consent-readback.json`.

## User-approved guest-specific OpenID consent

The user approved consent for the existing guest and the fresh browser pass.
A single Graph grant was created for consentType Principal, exactly that guest,
exactly the owned proof enterprise app and the same `openid profile email`
scope set previously granted for the main account. Its owned ID was recorded
immediately in the external manifest; the pre-change manifest was preserved.
The exact grant and existing directory inventory were read back successfully.

No tenant-wide consent, tenant policy change, User.Read/data-access scope,
declared API permission, guest/account mutation, role elevation or assignment
change was made. No browser sign-in was performed by this consent action.
Package binding and accepted gate 1 evidence are unchanged.
Safe evidence: `files\020a-gate2-guest-oidc-consent.json`.

The standard OpenID scope consent is represented by Microsoft's identity
resource in Graph; it is not downstream Graph data access. The proof now has
principal-specific identity consent for the main account and guest. Successful
guest sign-in still needs its actual browser observation.

## Guest login, data, valid POST and expiry observations

The user completed guest sign-in after the guest-specific consent grant.
Returned identity matches the approved guest; its deterministic owner matches
the expected guest key and differs from the main account's. Guest data returned
200, application/json, no-store with the expected synthetic label/items and
matching guest owner. The valid same-origin POST returned
200, application/json, no-store with synthetic/acknowledged true and that owner.

The subsequent reserved expiry GET returned 401, starting 346 seconds after
the identity page loaded, with no refresh or new sign-in reported. This
establishes rejection at that observed time, not a precise 300-second cutoff.
Image/download details and both edited-Origin outcomes were not included in
the report; they remain pending confirmation from retained logs or unperformed.
Do not replay with the expired cookie and call 401 a passed CSRF rejection.

Shared reservations are now sign-in 6/12 and human API 17/80, including all
eight reserved guest requests whether performed or not. Gate 2 is not accepted.

## Browser walkthrough checkpoint: remaining evidence not supplied

The user skipped the follow-up fields for image/download metadata and both
edited-Origin results. These remain unverified; skipped fields are not passed
criteria or approval to waive them. No further request or cloud mutation was
made in response, and gate 2 was not accepted.

Confirmed so far: main and guest login with distinct correct owners; main
Secure/HttpOnly/SameSite=None cookie attributes; guest JSON/no-store private
data and valid same-origin POST; main native PNG/download behavior; rejected
access at the observed post-expiry times. Still pending: explicit native asset
metadata/size, missing/wrong-Origin 403 evidence, controlled original expiry,
logout, restart and guest-assignment removal/fresh rejection/restoration.
Refresh enforcement remains reserved for gate 3 as already specified.

The owned proof resources and existing guest remain retained within the
original gate 2 review window, ending **2026-12-01 11:29 UTC**. No automatic
teardown, retention extension, gate 3 or real-application integration occurred.
Shared reservations remain sign-in 6/12 and human API 17/80; automated gate 2
usage is 7/30. Only gate 1 is accepted.

## User-approved simpler CSRF evidence path

The user clarified that the edited-Origin requests were not made because
clearing Origin in DevTools was unclear, and asked what they establish and how
to keep moving. They approved replacing manual header editing with one local
HTML page/button: a native cross-origin form POST while signed in, requiring
403/`origin_rejected`. This explicitly revises gate 2's evidence path, not the
server defense or the required real authenticated rejection.

The existing live same-origin JSON POST remains the positive control. Existing
offline `test_post_exact_origin_and_json` covers missing, null, incorrect HTTPS,
trailing-slash and HTTP Origin values. The two unperformed edited cases are
not retrospectively passed. A local-file form has an opaque/untrusted origin;
because the handler checks origin before content type, 401 or 415 would not
satisfy the revised live check.

The session-only page `files\020a-cross-origin-check.html` uses a normal form
and a user-clicked sign-in link. It has no scripts, automatic requests, polling,
cookie/token access, exported credentials or newly deployed resource. The
reviewed package documentation and brief describe this revised gate 2 scope.
Actual cross-origin rejection remains pending the user's button click.

Preparation is complete: the existing Origin regression passed offline,
including absent/null/incorrect-Origin rejection, and the page was checked for
one fixed-target, manually submitted form with no scripts or automatic-resource
loads. No deployment, cloud mutation or dependency installation was performed.
The documentation-only reviewed package binding is now
`D4CF938EB46F95182BD4CAD2CB86CAE1A33B3AADEFE185158B4C3599F7CD4216`.
The one-time local update verified that only the package README changed from
the preceding binding, and preserved accepted gate 1, target/outputs, directory
ownership/consent, counters and the original review expiry. Its manifest
snapshot is `manifest.before-simple-csrf-scope.json`.

One further guest sign-in plus two API requests (identity and the form POST)
are reserved. Shared reservations are now sign-in **7/12**, human API
**19/80**, refresh **0/8**, delay **0/4**. Automated usage remains gate 1
**12/20** and gate 2 **7/30**. These reservations do not record browser success
or grant gate 2 acceptance.

### Native cross-origin browser result

The user confirmed the fresh guest identity matched and reported the native
form result in Brave: "Access to
p020a-7c9e2a4f80b1-func.azurewebsites.net was denied. You don't have
authorization to view this page. HTTP ERROR 403." This establishes the live
cross-origin POST was rejected with 403; the fixture's
`{"error":"origin_rejected"}` body was **not observed**. No repeat request was
made, and the browser's exact Origin/Cookie headers were not inspected.

[Microsoft's Easy Auth documentation](https://learn.microsoft.com/en-us/azure/app-service/overview-authentication-authorization#mitigation-of-cross-site-request-forgery)
states that cookie-authenticated browser POSTs with unapproved/missing
Origin/Referer and no approved CORS origin are automatically rejected.
The configured redirect allowlist contains only the proof HTTPS origin, not
the local file. The result is consistent with this earlier platform rejection;
the rejecting layer was not directly traced and Python execution is not
claimed. This is not evidence that Brave hid a known JSON response.

The initial requirement for the Python error body was unnecessarily specific
about which layer should reject the request. The brief and package guide now
distinguish a real platform-boundary 403 from the Python JSON rejection.
Together with the prior successful same-origin JSON POST and the existing
offline exact-Origin cases, the native 403 supplies the requested live
cross-origin denial evidence without weakening platform controls or pretending
the edited-Origin requests ran. Gate 2 is still not accepted: remaining
logout/restart/admission-removal and expiry evidence is separate.

The safe observation is preserved as
`files\020a-gate2-cross-origin-browser-observation.json`.

The README-only clarification was reviewed/rebound locally to
`FED11261BB4A2ADF526E1F3317E21DC835677CD4CACD6E2DDED3FA1C8460885C`,
with `manifest.before-native-403-clarification.json` preserved. Target/outputs,
directory/consent, accepted gate 1, counters and the original expiry were
verified unchanged. No cloud request or mutation was dispatched.

The user declined the proposed next coordinated restart/expiry,
guest-assignment removal/restoration and logout pass. Those steps are paused;
no approval for their proposed mutations was granted and none was dispatched.
The guest account, assignment and consent remain in place. Gate 2 remains
unaccepted.

## Repeated 503 observations and handling

The user asked that recurring 503s be treated as a learning opportunity, not a
fresh surprise on each check. The observed pattern is approximately 60 seconds
of platform HTML 503 followed by a quick expected response after a bounded
backoff. It recurred after deployment and later checks, including when a prior
health invocation had succeeded. A specific cold-start or deployment-completion
cause has not been established; these are hypotheses, not accepted facts.

For checks covered by the approved retry policy, an initial 503 is an
intermediate observation: retain it, apply the approved 10/20-second backoff,
and assess the complete bounded sequence. Do not pause to reauthorize each
attempt within that policy. Escalate after exhaustion, a transport failure or
an unexpected non-503 outcome; never hide an incorrect authentication result.

This learned handling applies to the approved anonymous/read-only proof checks,
not automatic sign-in retries or blind replay of state-changing operations.
Any eventual real-application retry policy must distinguish safe reads from
mutations and preserve error visibility. No root-cause claim or production retry
implementation follows from the proof's successful retries.

## Remaining proof decisions

Gates 1 and 2 are user-accepted with their recorded limitations. Gate 2's strict
manifest/checker alignment remains offline work after the user's commit, not
permission to claim the omitted observations.

The reduced gate 3 still needs actual gateway callback/path forwarding,
protected JSON/image/download delivery, cache controls, denial of both direct
origins, a valid POST/cross-origin defense, a simple logout, basic
refresh/expiry observations and one 60-second response. No two-worker
experiment is required or authorized. Broader removal/restart/refresh-alias
claims remain unproven unless separately tested.

Existing proof resources require explicit retention/teardown decisions within
the unchanged review window. 020a remains open until gateway evidence review
and a user go/change/stop decision; real-application integration is separate.
