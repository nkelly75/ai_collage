# 020a: Authoring and proof results

**Status:** Bounded offline authoring approved on 2026-11-30, completed and
offline verified.
Gate 1 read-only hosting prerequisites were subsequently checked with separate
user approval, and the guarded preflight completed. No deployment,
Entra mutation, publishing or live fixture test had run at that point.
The user then approved gate 1 deployment and targeted repairs. Infrastructure
readback and the first publishing succeeded; health and identity checks passed,
but data initially returned a platform 503. A separately user-approved single
data-only retry returned the expected 401 JSON without deployment changes.
The user then approved republish/restart, host-version confirmation and a
cost/retention review. Republish/restart and configuration readback succeeded,
but post-restart identity returned a platform 503. A separately approved
identity-only retry subsequently returned the expected 401 JSON.
The user-approved bounded 503-backoff sequence then passed all three checks,
preserving its initial failures. Immediate checks without backoff remain unreliable;
actual host v4 is observed;
cost data has no reported usage yet, and resources are retained within the
existing review window. The user accepted gate 1 on 2026-11-30 with these
limitations; acceptance is persisted in the existing manifest. No unattended
retry, size increase or later gate was performed.
This accepts the isolated hosting gate, not authentication/gateway compatibility,
production readiness or the complete 020a proof.

See the [brief](020a-hosting-and-authentication-proof.md),
[020 parent](020-authentication-and-deployment.md) and
[living design](../auth-deploy.md) for scope and approval boundaries.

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
| 1: Functions hosting/storage/publishing | Infrastructure/readback and first publish succeeded. Health/identity passed; data 503 blocks gate acceptance. No corrective retry yet. |
| 2: Secretless Easy Auth/admission | Not executed; no cloud acceptance. |
| 3: Front Door/SWA/browser | Not executed; no cloud acceptance. |

Cloud fixture requests, sign-ins, refresh attempts, delayed invocations and
deployments executed by this authoring pass: **zero**. No proof resources were
created, so this pass incurred no proof-resource hosting charges.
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

## Remaining proof decisions

Gate 1 is accepted with its bounded-backoff and cost/retention limitations.
Direct secretless bootstrap, proxy callbacks and cookie attributes, bounded
refresh/removal behavior, negative ingress/CSRF cases and observed scale-out
remain live proof requirements. Neither a compiled template nor configured
scale limit is evidence that those criteria passed.

The original authoring pass created nothing; the later gate 1 deployment has
resources to retain or explicitly tear down. Later execution requires reviewed
corrective tests and user-triggered gates. 020a itself
remains open pending evidence review and a user go/change/stop decision.
