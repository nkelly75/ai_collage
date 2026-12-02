# 020: Authentication and deployment

**Status: Complete and closed with user acceptance on 2026-12-02.**
All numbered subphases, 020a through 020e, are closed. The private hosted
application, main/guest workflows and direct Blob image delivery are accepted
within their recorded learning scope; see the
[parent closeout](#parent-closeout-2026-12-02). Pilot onboarding and operator
inspection remain optional, separately scoped follow-ups, not unfinished
subphases or authorization for new work.

[020a](020a-hosting-and-authentication-proof.md) gates 1, 2 and 3 are
user-accepted as a successful bounded proof with limitations. The
[gate 2 closeout](020a_results.md#gate-2-closeout-user-accepted-learning-result)
records what was demonstrated and the user's acceptance of unperformed checks,
without treating them as passes. The checker/manifest now records that limited
acceptance. [Reduced gate 3 preparation](020a_results.md#gate-3-preparation-completed-offline)
is complete; [gate 3 execution](020a_results.md#latest-gate-3-browser-results-2026-11-30)
has deployed/finalized the gateway and passed automated boundaries using the
pinned, proof-local official SWA CLI. Main/guest browser results and the repaired
60-second request are recorded; [gate 3 closeout](020a_results.md#gate-3-closeout-user-accepted-successful-proof)
records the user's successful closure and original retention cutoff.
The separately authorized [cloud retirement](020a_results.md#cloud-retirement-2026-12-02)
has verified Entra cleanup and actual Azure group absence. The separately
authorized proof source removal is complete; results and external evidence
remain preserved. Two-worker experiments were excluded. The former
`infra\proofs\020a` package is retired, not current deployment tooling.
Real-application integration/deployment subsequently
completed through 020b and [020c](020c-real-application-deployment.md).
020c is user-accepted and closed with limitations at HTTP concurrency 16/one
instance; models were disabled at closeout. [020d](020d-hosted-model-enablement.md)
is complete and closed with explicit user acceptance on 2026-12-02 following
main/guest hosted testing; live mode remains enabled.
[020e](020e_results.md) subsequently completed direct Blob delivery and
user-led renewal/guest-browser checks. Broader pilot work remains separate.
Session handling is **user-accepted as good enough for now** following natural
expiry and easy sign-in again on 2026-12-02; see the
[observation](020d_results.md#natural-session-expiry-and-sign-in-user-observation-2026-12-02).
This is normal-use evidence, not a measured eight-hour boundary or guest-removal
revocation test; historical unperformed checks are not retroactively passes.

## Goal and prerequisites

Build confidence in a private authenticated Azure deployment of the existing
Functions-backed collage application, then integrate only after hosting and
authentication feasibility are demonstrated.

Bounded [018](018-local-conversation-and-preview.md) and
[019](019-storage-abstraction-and-blob-persistence.md) are closed. They provide
the local UI/API and Local/Blob persistence, not deployed authentication.
Preserve the [blueprint](001-project-blueprint.md) direction and current
[architecture](../architecture.md).

## Documentation responsibilities

- [auth-deploy.md](../auth-deploy.md) is the living design: selected direction,
  tentative choices, trust boundaries, alternatives and open questions. Mark
  proposed, proof-verified and application-implemented behavior separately.
  Its [020a technical handoff](../auth-deploy.md#020a-findings-to-carry-into-implementation)
  captures reusable configuration and tooling knowledge without repeating evidence.
  Subsequent integration/deployment briefs should use it as their baseline,
  retaining thin standard deployment tooling rather than the proof framework.
- This parent tracker holds outcomes, stage boundaries, approval and status.
- Granular briefs specify executable scope and acceptance criteria; their
  separate results records hold evidence, limitations and accounting.
- [The planning index](README.md) summarizes status and links.
- Update implemented architecture and usage guides as approved behavior lands,
  not to describe a proposed deployment as operational.

## Scope and direction

020 covers feasibility, application integration and private deployment in
separately approved stages. Technical choices and exclusions are maintained in
[auth-deploy.md](../auth-deploy.md), not repeated here. Hosting/authentication
feasibility must be established before real application integration.

## Agreed application delivery strategy

Use **one intended application environment**, with **`ai-collage-prod`** as
the agreed target RG name. Initial functional testing can happen there; no
additional hosted dev/test environment is required. This is delivery direction,
not authority to provision it now. The next brief should specify exact resource
names/parameters and use the [technical handoff](../auth-deploy.md#020a-findings-to-carry-into-implementation)
and [data lifecycle](../auth-deploy.md#application-environment-and-data-lifecycle)
rather than re-creating proof infrastructure or evidence machinery.

Reuse the **same established non-admin guest account** from 020a. Establish the
main-account real workflow first, then guest access and cross-user project/asset
isolation before inviting Emma. A new registration needs its own assignment
and appropriate consent; proof grants are not transferable.

Expect an iterative first deployment, not a flawless first attempt. Use
declarative Bicep and thin PowerShell wrappers around standard tools; inspect
partial ARM/deployment state, repair the relevant declaration or publish step,
and deploy again within the approved scope. Incremental ARM deployment is not
rollback and does not guarantee property-level merging. Entra changes and
package publishing need their own repeatable handling and targeted readback.

The user accepts discarding **initial test collage projects in the application
environment** as functionality settles; backups, backwards compatibility and
migrations are not initial-rollout requirements. Existing development/archive
data and original source photos remain out of scope for deletion. This does
not waive real authentication or cross-user isolation requirements.

Once deployment is settled, an optional fresh-resource redeployment may provide
extra confidence. It is not a first-release prerequisite or deletion approval:
agree its exact resource/test-data scope first, including effects on identities,
generated hostnames, permissions and callbacks. Do not automatically delete the
RG. Before later projects become valued data, explicitly revisit preservation.
No new cloud operations, model allowance or proof-retention extension is
authorized by recording this strategy.

## Stages and approval gates

| Stage | Intended outcome | Current gate/status |
|---|---|---|
| Design and proof planning | Maintain the living design; select exact hosting/proof scope and spending boundaries. | Initial proof planning completed through 020a; subsequent briefs retain separate scope and approval. |
| [020a: Isolated hosting/authentication proof](020a-hosting-and-authentication-proof.md) | Minimal static page and Functions API establish compatible hosting, gateway cookie/authentication flow, admission, trusted ingress, API/image/download behavior and bounded request duration. | Complete and closed with documented limitations; [gate 3 closeout](020a_results.md#gate-3-closeout-user-accepted-successful-proof). Cloud/Entra retirement and proof-source removal are complete; no two-worker experiments. |
| [020b: Application authentication and ownership](020b-application-authentication-and-ownership.md) | Adapt the real API/UI for verified request identities, admission, owner-scoped storage, session UX, CSRF protection and hosted bypass rejection. Preserve explicit local/offline development. | Complete and closed; [results](020b_results.md). Subsequent deployed configuration and hosted workflow acceptance are recorded in 020c/020d, without changing the original closeout evidence. |
| [020c: Real application deployment](020c-real-application-deployment.md) | Create `ai-collage-prod` using Bicep, thin PowerShell wrappers and committed non-secret configuration; configure the permanent Entra registration, managed identities, storage, gateway and publishing. | Complete and closed with explicit user acceptance and limitations; concurrency 16/one instance applied and read back, models disabled. [Results](020c_results.md) record accepted image delays/503s and uncompleted hosted/session/access checks without claiming passes; [operator guide](../infra/application/README.md). |
| [020d: Hosted model enablement and user-led acceptance](020d-hosted-model-enablement.md) | Persistently enable the existing main/guest hosted collage workflow; user tests generation, refinement, history, downloads and reopen. | Complete and closed with explicit user acceptance on 2026-12-02; main/guest workflows and PNG download confirmed. [Results](020d_results.md); live mode remains enabled, zero agent inference calls. Emma/pilot onboarding remains separate. |
| [020e: Direct Blob image delivery](020e-direct-blob-image-delivery.md) | Reliability-first direct delivery of project photos, thumbnails, previews and PNG downloads using ten-minute, read-only user-delegation SAS URLs with automatic renewal. | Complete and closed with user acceptance on 2026-12-02. [Results](020e_results.md) record delivery, conversation/download behavior, idle-expiry renewal and positive guest feedback in Brave. Zero agent inference; no browser/benchmark campaign or general tuning. |

A successful isolated proof is not acceptance of the full application and does
not authorize the next stage. Record unresolved findings; change the hosting or
authentication approach, narrow scope or stop if the arrangement is unsuitable.
Retain the scoped browser/Python diagnostics from 020c through 020d. Later
hiding/disabling, especially visible UI extras, must be reversible and
configuration-driven rather than removing the diagnostic capability. The
separately accepted [UI cleanup](020_ui_cleanup_results.md) made those controls
URL-opt-in while retaining collection/export behavior.
The user committed the 020b planning work and switched to `nkelly/web-deploy`
before authorizing implementation. This tracker does not authorize Git changes.
Proof-resource housekeeping is complete as recorded above.

## Deferred operator data inspection

Deferred operational follow-up for supporting initial testers such as Emma;
not part of completed 020e or a prerequisite for parent-020 closure. Application users must remain
isolated, while an explicitly authorized operator may inspect saved data
alongside logs to diagnose a reported problem.

- **Access:** consider `Storage Blob Data Reader` for the operator identity,
  scoped only to the `collage` container in `stclgnk75proddata`. Resource/Entra
  ownership alone does not grant Entra-authenticated Blob data access. This
  would permit reading all users' data in that container, not editing/deleting
  it; it must not change application admission or enable storage keys.
- **Locate a user:** use canonical lowercase tenant and object IDs. For a guest,
  use the guest object's ID in this application's tenant, not a home-account
  ID or email. The current owner key is `u-` plus the lowercase SHA-256 hex
  digest of the ASCII string
  `ai-collage-owner-v1:<tenant-id>:<object-id>`; see `api\access.py`.
- **Locate authoritative records:** under `web-v4/users/<owner-key>/`, start
  with `published/<project-id>.json`. Follow its references to the saved
  project, conversation/proposal/request records, photos and previews. Do not
  assume the newest `candidates/<project-id>/...` folder is published/current;
  intermediate or abandoned candidates are not authoritative.
- **Correlate evidence:** combine those records with the tester's actions,
  timestamps, route categories and request IDs from browser diagnostics and
  application logs. Current logs deliberately omit user/project IDs, so a
  tenant/object ID locates storage but is not a direct log-search key. Preserve
  that privacy boundary rather than adding identities, prompts or photo data
  to logs implicitly.
- **Later deliverable:** document a read-only operator runbook with a small
  local identity-to-prefix helper if useful. Keep inspection separate from
  running application commands that could write state or dispatch inference.

This records a future plan only. No operator data-access role, helper or
runbook has been provisioned by this discussion. Separately approve the
identity/scope before granting access and the target/data scope before live
inspection. Preserve original photos, saved projects and archives; do not
broaden guest access or grant the operator write permissions by default.

## Proof boundary and testing sequence

Use stub data, a minimal Functions API and static page. Do not connect real
collage projects, photos or Foundry. The 020a brief owns the exact test
configuration, steps, measurable acceptance criteria and execution/teardown
limits; this parent is not an executable test plan.

Establish the main-account path first, then test a distinct developer-controlled
personal Microsoft account invited as a guest with app access and no Azure
resource or directory administration roles. Use a separate browser profile;
an alias of the main account is not an independent test identity. Invite Emma
after that path works. Full project isolation must be tested during real
application integration, not inferred from identity-only proof success.
The user selected an accepted non-admin proof guest on 2026-11-30 and intends
to retain it for those later real-UI trials; proof teardown does not delete it.

## Cost assumptions and live-service guardrails

Public USD retail research on 2026-11-29:

| Item | Planning assumption |
|---|---|
| Front Door Standard | $35/month equivalent; billed per deployed hour or partial hour, independent of user traffic. |
| SWA Standard | $9/month in the West Europe public retail meter; documented manual Front Door integration uses Standard. |
| Combined hosting baseline | Roughly $44/month equivalent before traffic, Functions, storage, diagnostics, model usage, taxes or currency/account-specific adjustments. Not a whole-application quote. |
| European Front Door traffic | $0.009 per 10,000 requests, $0.083/GB delivered to clients and $0.02/GB forwarded to origins. |

Sources: [Front Door pricing](https://azure.microsoft.com/en-us/pricing/details/frontdoor/),
[billing](https://learn.microsoft.com/en-us/azure/frontdoor/billing),
[SWA retail meter](https://prices.azure.com/api/retail/prices?currencyCode=USD&%24filter=productName%20eq%20%27Static%20Web%20Apps%27%20and%20meterName%20eq%20%27Standard%20App%27%20and%20armRegionName%20eq%20%27westeurope%27),
and [manual SWA integration](https://learn.microsoft.com/en-us/azure/static-web-apps/front-door-manual).

The user accepts considering this cost and later teardown if usage does not
warrant continued spending. This is not approval to deploy or a spending cap.
Refresh prices for the selected configuration and define explicit resource,
test/retry, spending and teardown boundaries in 020a before execution.
An idle profile still incurs its base fee; budget alerts are notifications,
not hard caps. Preserve existing stored data during any teardown.

020a separates offline authoring approval from user-triggered cloud execution,
including discovery and what-if. A draft or authoring approval does not authorize
Azure/Entra changes, live application execution, installations or Git writes.
No model calls are included in the isolated proof. Existing approved evidence
and unused historical service allowances are not permission for new work.

## Acceptance and results

Each stage needs its own measurable criteria, evidence and user acceptance.
The isolated package has [offline and live gate results](020a_results.md),
including user-accepted hosting, direct authentication and composed gateway
behaviour, not an application-integration result. Parent completion requires
explicitly agreed outcomes and closeout; maintaining a design document or
proving login alone does not establish authenticated deployment readiness.

## Parent closeout, 2026-12-02

The user requested tracker closeout after the successful 020e main/guest
workflow and idle-renewal observations, subject to no remaining required checks
or subphases. All numbered stages 020a-020e are complete; no further acceptance
campaign is required for this bounded phase.

The resulting application has private authenticated hosting, explicit admission,
owner-scoped persistence, enabled main/guest model workflows and short-lived,
direct Blob image/download delivery. Original photos and archived data remain
preserved. The isolated proof's Azure/Entra resources and source tooling are retired.
Granular evidence and limitations stay in the linked stage results.

Historical unperformed cross-account negative, timed session-boundary and
guest-removal checks remain unperformed, not retroactive passes. Natural session
expiry/sign-in and current main/guest usability are user-accepted; closure does
not certify general reliability, resolve every historical 503 or close the
blueprint's broader product phases.

Emma/pilot onboarding, read-only operator inspection, optional fresh-resource
redeployment, additional performance work and the possible SAS/Front Door lesson
are deferred follow-ups, not open 020 subphases. Each needs its own appropriate
scope/approval. Production remains deployed with live mode enabled and existing
capacity/session/admission safeguards. This documentation closeout authorizes
no Git writes, cloud operations, data inspection/deletion or model calls.
