# 020: Authentication and deployment

**Status:** [020a](020a-hosting-and-authentication-proof.md) gates 1, 2 and 3 are
user-accepted as a successful bounded proof with limitations. The
[gate 2 closeout](020a_results.md#gate-2-closeout-user-accepted-learning-result)
records what was demonstrated and the user's acceptance of unperformed checks,
without treating them as passes. The checker/manifest now records that limited
acceptance. [Reduced gate 3 preparation](020a_results.md#gate-3-preparation-completed-offline)
is complete; [gate 3 execution](020a_results.md#latest-gate-3-browser-results-2026-11-30)
has deployed/finalized the gateway and passed automated boundaries using the
pinned, proof-local official SWA CLI. Main/guest browser results and the repaired
60-second request are recorded; [gate 3 closeout](020a_results.md#gate-3-closeout-user-accepted-successful-proof)
records the user's successful closure and unchanged retention cutoff.
Two-worker experiments are excluded; reusable test UI belongs under
`infra\proofs\020a`. Real-application integration remains separately gated.
The parent phase is not complete.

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

## Stages and approval gates

| Stage | Intended outcome | Current gate/status |
|---|---|---|
| Design and proof planning | Maintain the living design; select exact hosting/proof scope and spending boundaries. | 020a drafted with agreed direction and proposed configuration/limits for review. |
| [020a: Isolated hosting/authentication proof](020a-hosting-and-authentication-proof.md) | Minimal static page and Functions API establish compatible hosting, gateway cookie/authentication flow, admission, trusted ingress, API/image/download behavior and bounded request duration. | All three gates user-accepted as a successful bounded proof with documented limitations; [gate 3 closeout](020a_results.md#gate-3-closeout-user-accepted-successful-proof). Retention follow-up remains open; no two-worker experiments. |
| Application authentication/ownership integration | Replace the fixed development owner with verified request-specific ownership; add admission, session UX, CSRF protection and deployment bypass rejection across the real workflow. | Requires proof results, a go/change/stop decision and separate implementation brief approval. |
| Private pilot deployment and acceptance | Deploy repeatably with managed identity and operational controls; verify main account, separate non-admin guest and cross-user project isolation before inviting Emma. | Separately scoped and approved after integration readiness; numbering remains open. |
| Hosted measurement and optional follow-up | Measure the deployed workflow and consider evidence-driven performance changes. | Separate approval; not a prerequisite for the isolated proof and does not reopen 019. |

A successful isolated proof is not acceptance of the full application and does
not authorize the next stage. Record unresolved findings; change the hosting or
authentication approach, narrow scope or stop if the arrangement is unsuitable.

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
including user-accepted hosting/direct authentication, not a completed gateway
or application-integration result. Parent completion requires
explicitly agreed outcomes and closeout; maintaining a design document or
proving login alone does not establish authenticated deployment readiness.
