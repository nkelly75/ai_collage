# 020a: Isolated hosting and authentication proof

**Status:** Gates 1, 2 and 3 are user-accepted as a successful bounded proof
with recorded limitations.
The user agreed to gate 2's bounded learning closeout on 2026-11-30 rather
than continuing the exhaustive browser checklist; see the
[closeout and evidence](020a_results.md#gate-2-closeout-user-accepted-learning-result).
The checker/manifest now records that revised acceptance.
[Reduced gate 3 preparation](020a_results.md#gate-3-preparation-completed-offline)
is complete, and the user-triggered gateway deployment, official CLI publishing,
finalization and automated negative checks have succeeded. See
[gate 3 execution](020a_results.md#latest-gate-3-browser-results-2026-11-30).
Main/guest browser results and the successful repaired 60-second request are
recorded; [gate 3 closeout](020a_results.md#gate-3-closeout-user-accepted-successful-proof)
records explicit successful closure on 2026-11-30. The subsequently authorized
[cloud and source retirement](020a_results.md#cloud-retirement-2026-12-02)
completed on 2026-12-02. Two-worker experiments were excluded.
The sections below preserve the historical execution brief, not current
commands or authorization to recreate the proof. Real-application work has its
own briefs and tooling.

The [020 parent](020-authentication-and-deployment.md) owns phase status,
approval and the main-account/non-admin-guest/Emma sequence.
[auth-deploy.md](../auth-deploy.md) owns the evolving technical design.
This brief specifies the isolated executable proof;
[020a results](020a_results.md) records completed authoring and will hold actual
configuration, evidence, limitations and accounting.

## Outcome and boundaries

Establish whether Python Functions on Flex Consumption can support the proposed
SWA/Front Door, Easy Auth and same-origin cookie arrangement before integrating
the real collage application. Prefer managed identities and no runtime secrets.
Use East US for Functions/storage and the smallest instance reasonably expected
to run the fixtures. The user approved East US 2 for the public SWA shell after
live validation established that Static Web Apps does not support East US.

Author the anticipated package in one separately approved offline pass, but
deploy and learn through three user-triggered gates. A deployment success message
is not proof acceptance. Failed prerequisites stop the next gate.

Included: concrete Bicep and PowerShell automation, minimal Python Functions,
standalone HTML/JavaScript, synthetic JSON/PNG fixtures, offline checks,
bounded live verification, sanitized evidence and explicit teardown.

Excluded: changes to the real `api`, React `web`, engine, agent or storage
contracts; real projects/photos; existing application Blob containers; Foundry
or model calls; application ownership integration; CI/CD; custom domains;
App Service/Premium fallback; VNet/private endpoints; Redis; custom sessions;
Key Vault unless separately agreed; migrations and old-data cleanup.

Synthetic identity-labelled responses are not proof of real project isolation
or production renderer capacity. Nothing in 020a reopens completed 018/019.

## Approval and Autopilot contract

| Boundary | Permitted work after its separate approval |
|---|---|
| Documentation | Draft/refine this brief and directly related design/tracker links. |
| Authoring | Approved on 2026-11-30. Autopilot writes all three gates' automation, fixtures, tests and instructions together; performs offline validation and reports remaining compatibility assumptions. |
| Remaining-proof dependencies | On 2026-11-30 the user approved carefully chosen Python/npm dependencies needed for the remaining 020a steps, including local installation, with notification afterwards. Prefer existing dependencies, keep changes proof-scoped and update applicable manifests/locks. This does not approve global/runtime/toolchain upgrades or expand the cloud/service/spending scope. |
| Execution | The user explicitly triggers each cloud preflight, what-if, Entra action, deployment/publish, live check, corrective repeat and teardown. No unattended all-gates command. |
| Acceptance | Review evidence after each gate; user acceptance is required before proceeding. After gate 3, make an explicit go/change/stop decision before real integration. |

Cloud discovery and what-if are live operations, not offline validation.
Authoring approval does not authorize them. No implicit login, runtime/toolchain
installation, provider registration, subscription switching, Git
writes or cloud cleanup. Report missing prerequisites rather than changing them.
Remote Python builds occur only during user-triggered publishing.

Ordinary authoring corrections can remain within approved scope. A live failure
requiring another plan, larger instance, secret, broader permission, new service
or exceeded allowance returns for discussion; do not silently fall back.
Later gates can be revised from actual evidence without rewriting passed results.

Recurring platform 503s are an expected transient candidate in this proof.
Within a separately approved bounded retry sequence, record the initial failure
and finish that sequence rather than treating each 503 as a new blocker.
Escalate when the cap is exhausted or a transport/unexpected non-503 outcome
occurs. This is handling learned from observations, not proof of cold starts
or permission to replay authenticated/state-changing operations.

## Isolated package and configuration

Keep the proof under `infra\proofs\020a\`, separate from the existing development
deployment. Use concrete modules/scripts rather than a general deployment
framework. The package must include:

- Bicep for hosting/storage/identities and separately deployed gateway/static
  hosting, with reviewable authentication and ingress configuration.
- PowerShell entry points for offline validation, explicit stage preview/apply,
  Entra setup, package publishing, bounded verification and explicit teardown.
- A minimal Python Functions project, standalone static UI and focused tests.
- A README stating prerequisites, exact user-run commands, gates, safe outputs
  and cleanup. Scripts do not install their prerequisites.

Reuse modules later only after review. Fixtures are disposable and must not
automatically become production endpoints. Do not copy or import the real
collage application merely to exercise platform hosting.

The user clarified that the proof's outcome is a well-grounded understanding of
what works for the real collage UI, followed by simpler, conventional deployment
automation for that application. Do not carry the proof's orchestration,
test-account lifecycle and evidence machinery wholesale into production.
Retain useful platform configuration and essential safety checks; design the
real application's Bicep and deployment scripts separately from this proof.

| Setting | Draft selection / requirement |
|---|---|
| Region | East US for Functions/storage; user-approved East US 2 for SWA because East US is unsupported. Front Door is global. Verify selected offerings/runtime in the user-triggered preflight. |
| Resource boundary | One dedicated proof resource group, explicitly named and confirmed; reject existing development/Foundry groups and unrelated resources. No adoption by name alone. |
| Runtime | Functions v4, Python 3.12, remote Linux build. Verify availability; no runtime/toolchain upgrade. Proof-scoped dependency installs are covered by the separate approval above. |
| Compute | Flex Consumption, initially 512 MiB, zero always-ready instances and HTTP concurrency 1. This sizes stubs only, not the real renderer. If inadequate, stop and propose the next supported size. |
| Scale | Request maximum on-demand instances 1. Current hosting docs permit this; older official templates enforce 40. Verify actual support and read back the value; do not accept an inflated default. A separately triggered scale-out test may temporarily use 2. |
| Storage | One dedicated StorageV2 Standard_LRS host/deployment account with a private deployment container; no anonymous blobs or Shared Key access. Public service endpoints remain authenticated; no storage firewall/VNet scope. |
| Identities | A dedicated Easy Auth user-assigned identity, attached only to this Function App; separate host/deployment service identity. Grant only documented, necessary storage roles. Neither receives collage/Foundry permissions. |
| Frontend/gateway | One SWA Standard site and one Front Door Standard profile/endpoint; generated gateway HTTPS hostname; no SWA-linked Functions API or repository-connected publishing. |
| Diagnostics | One bounded Application Insights/workspace pair if required by the authored verification; managed-identity ingestion, no private claims/cookies/tokens in logs, 30-day retention and explicit cost settings. |
| Session test configuration | Fixed five-minute proof cookie lifetime, no refresh grace or indefinite renewal. This is a shortened acceptance fixture, not a production lifetime decision. Verify supported settings and actual behavior. |
| Request deadlines | Synthetic delayed response exactly 60 seconds; application deadline 90 seconds, Front Door origin timeout 120 seconds and client deadline 150 seconds. No increase to real application budgets. |

Configuration must separate Azure subscription/tenant/resource IDs, approved
user object IDs and gateway hostname from source. IDs are not secrets, but
evidence should avoid unnecessary personal information. Reject incomplete or
conflicting targets rather than selecting an account or guessing an identity.
Use deterministic names within the confirmed boundary so reapplying does not
create another proof stack.

## Fixture contract and trust

The static shell displays its proof-only purpose and offers sign-in, identity,
JSON, PNG, download, harmless POST, delayed-response and logout actions. It
contains no private data, credentials, automatic sign-in loop, background
polling, automatic mutation retry or real collage controls.

| Proof route | Contract |
|---|---|
| `GET /api/proof/health` | Constant small readiness response, no identity/data. Operator-IP restriction protects it in gate 1; Easy Auth protects it with all other fixtures from gate 2 onward. |
| `GET /api/proof/identity` | Return a minimal verified tenant/object identity and proof owner key, not raw principal headers, provider tokens or all claims. |
| `GET /api/proof/data` | Small synthetic identity-labelled JSON, with `Cache-Control: no-store`. No project enumeration or storage writes. |
| `GET /api/proof/image` | Bundled synthetic PNG, at most 64 KiB, with image content type and no-store. Browser image request uses the same-origin cookie. |
| `GET /api/proof/download` | The same deterministic PNG with attachment disposition; private browser download without a bearer token in its URL. |
| `POST /api/proof/action` | Strict small synthetic JSON; return an acknowledgement without persistence. Reject invalid input and disallowed/missing browser origin according to the authored CSRF policy. |
| `GET /api/proof/delay` | One fixed 60-second wait and small JSON result; no arbitrary duration, resource loop, downstream service or detached work. |

Function-key `authLevel=anonymous` may be used because Easy Auth protects every
fixture route. It is not anonymous application access. Fail closed on missing,
invalid or ambiguous verified tenant/object claims. Never trust a supplied
owner, email or forged `X-MS-CLIENT-PRINCIPAL` as authentication.

Use a tenant-specific provider, explicit approved identities and Entra
assignment-required admission. Do not rely on tenant membership alone or
administrator status. Global Administrators are exempt from Entra's assignment
requirement, so the proof must also explicitly reject identities outside its
approved set at the protected backend.

### Admission removal and sessions

The user selected expiry-bound removal: block new sign-ins after admission is
removed; an already authenticated session may continue until its original
expiry. Earlier denial is acceptable, but indefinite continuation is not.
This is not a requirement for immediate invalidation of every cookie.

For this test, remove the non-admin guest's Entra assignment, not the platform's
fixed approved-identity filter in a way that would test a different policy.
Check both the retained browser session and a fresh browser sign-in. Existing
session claims are not evidence of current directory assignment.
No per-request Graph lookup or custom session database is required.

Do not request provider refresh tokens merely to keep the proof logged in.
Test refresh before and after expiry, including repeated refresh attempts;
zero grace alone must not be assumed to prevent pre-expiry renewal.
If supported platform/gateway settings cannot enforce the bounded policy,
record the incompatibility and stop for a design decision. Do not introduce
custom sessions, Redis or silently permit access beyond the original expiry.
Restore the guest assignment only through a separately triggered action.

## Sequential execution gates

### Gate 1: Functions hosting, storage and publishing

Before mutation, show the explicit target, resource inventory, storage roles,
runtime, size/scale settings and expected charges. User-triggered preflight
checks region/runtime, tooling, permissions, providers and existing names;
what-if must not propose changes outside the proof boundary.

Deploy host/storage/service identities and minimal Functions. Publish through
Microsoft Entra-authenticated deployment with SCM/FTP basic authentication
disabled, requesting the Linux remote build. Read back effective settings;
verify both host startup and an actual readiness fixture response. Private
fixtures must still reject absent identity; gate 1 does not invent test claims
or weaken their validation to obtain a success response.

Before Easy Auth is installed, restrict application ingress to the explicitly
approved operator source IP. Do not expose anonymous fixtures to the internet.
Keep application and SCM/deployment policies separate and least-privilege;
publishing must still work while application restrictions are active.

Pass requires successful startup, identity-based host/deployment storage,
requested size/scale/concurrency, bounded responses and a user-triggered
republish/restart. Storage key fallback or deployment credentials are failures.
No SWA/Front Door resources are created in this gate.

### Gate 2: Secretless Easy Auth and admission

Inspect the main account's existing tenant object without creating a duplicate.
Create only explicitly named proof app registration/service principal,
federated credential and necessary assignments. Never grant guest Azure or
directory administration roles. Any invitation of a second account must be
explicitly triggered and its identity confirmed; do not invite Emma.

Configure the dedicated managed identity as the Easy Auth client assertion
credential from the start. Use the documented
`OVERRIDE_USE_MI_FIC_ASSERTION_CLIENTID` setting and provider registration
reference, not an empty credential that falls back to implicit flow.
No temporary client secret or Key Vault bootstrap is authorized.

Initially use the direct Functions callback within the restricted operator
network path. Prove fresh sign-in, verified claims, unauthenticated API 401,
authenticated-but-unadmitted 403, separate non-admin guest access and clean
logout. Repeat after a host restart. Test missing/forged principal headers,
malformed identity and CSRF rejection through the actual platform boundary.
Offline header decoding tests do not establish this trust.

The user approved a simpler gate 2 CSRF evidence path during the walkthrough:
retain the live successful same-origin JSON POST, then use a manually submitted
form from an external local HTML file while freshly signed in to obtain a real
403 at the platform boundary. A local file has an opaque/untrusted origin.
Easy Auth can reject cookie-authenticated browser POSTs from untrusted origins
before Python, so a plain browser 403 need not include fixture JSON. Record
that distinction; do not claim the Python `origin_rejected` response was
observed unless it was. Do not relax the CORS/redirect allowlists to force the
request through the platform defense.
The fixture also checks origin before form content type, so 415 is not a pass.
The existing offline tests cover absent, null and incorrect HTTPS Origin values;
do not claim that both manual header-editing cases were observed live.
The local page has no scripts, automatic requests, cookie export or resources
to deploy. A 401 is not an authenticated CSRF pass.

Record session/refresh observations, shortened expiry settings and admission
removal behavior. A prerequisite failure stops gateway deployment. If final
gateway controls are needed to complete the bounded refresh policy, mark that
criterion pending for gate 3 rather than declaring it passed.

#### User-approved gate 2 closeout amendment

The user accepted the observed secretless main/guest login, authenticated
fixtures, anonymous/forged rejection, cookie attributes, native cross-origin
403 and observed post-session 401s as sufficient for this learning gate.
The expiry observations do not prove an exact 300-second cutoff.
Logout, authenticated restart/session survival, assignment removal/fresh
rejection and omitted native-asset metadata remain unperformed, not passed.
This amendment supersedes the earlier exhaustive gate 2 checklist as a
closeout requirement. Preserve its historical evidence and limitations.

The schema 2 checker/examples and local acceptance are now aligned during
offline preparation after the user's commit, without invented observations.
No additional gate 2 live experiments are required.
Retain a simple logout and basic refresh/expiry check in gate 3.

### Gate 3: Front Door, SWA and browser acceptance

Only after accepted prerequisite gates and reviewed charges, deploy/publish the
static site and gateway. Route pages/assets to SWA, `/api/*` directly to
Functions and `/.auth/*` to Easy Auth. Configure forwarded-host handling and
the gateway callback; remove the obsolete direct-host callback after testing.
Never run API traffic through SWA's 45-second proxy.

Use the SWA publishing token only in the publishing process, not source,
command-line arguments, persistent settings, transcript or evidence.
Retrieve it only during user-triggered publishing and clear process-local
credentials afterwards. Prevent automatic keychain/file persistence.
Treat this as a publishing secret even though runtime auth is secretless.
Do not print tokens or save deployment profiles.

Apply final origin controls: Functions allows `AzureFrontDoor.Backend` AND
the exact `X-Azure-FDID`, denies unmatched sources, and no longer allows the
temporary operator application-IP exception. Configure SWA's corresponding
service-tag/required-header/forwarded-host restrictions. Keep authenticated
publishing access separate. Verify both direct hostnames are unusable for
application requests, including attempts with copied gateway/principal headers.

Disable gateway caching on all auth/API/image/download routes and send
no-store responses. SPA fallback must not turn API 401/403/404 or missing assets
into successful HTML. Configure health probes deliberately: a protected route
returning 401 is not an origin outage; any public probe exception must be
explicitly listed, return only a constant and expose no identity/data.

The user-approved reduced pass requires the ordinary user-led gateway browser
flow, private `<img>` and download requests, correct JSON/error content types,
CSRF protection, a simple logout, basic refresh/expiry observations and the
60-second response beyond SWA's limit.
Use separate profiles for main and non-admin guest. Automated Verify covers
anonymous/forged/direct-origin negatives; no extra unadmitted profile is required.
Identity-labelled JSON and private responses must
not leak through caching or retained UI state. The shared synthetic PNG tests authenticated delivery, not
per-user asset ownership.

Two-worker experiments are explicitly skipped by the user. Retain maximum 1;
do not run ScaleTwo/ObserveScale or claim multi-instance correctness.
The elaborate assignment-removal exercise, restart/session-survival test and
exhaustive refresh-alias matrix are not blocking requirements for this reduced
learning proof. Record them as unproven, not successful, and do not claim an
exhaustive renewal/URL-normalization guarantee.

Before deploying, improve the existing `infra\proofs\020a\ui` so the grouped
walkthrough shows safe statuses, timings and relevant headers directly,
without DevTools header editing. Keep reusable/temporary test UI code under
`infra\proofs\020a`; private manifests/evidence and generated configuration
remain external. The checker/examples are aligned and preparation completed
after the user's gate 2 commit; this scope amendment
does not itself authorize provisioning, publishing or broader service limits.

## Offline verification and evidence

Authoring checks cover Bicep compilation, PowerShell syntax/target guards,
fixture input/identity/CSRF behavior, UI error states and configuration invariants
(private storage, no secrets/basic auth, explicit auth/cache/ingress settings).
Use existing tools; missing tools require separate installation approval.
Necessary Python/npm dependencies for remaining proof work are covered by the
approval above. No Azure queries, remote builds or paid services during these checks.

Live evidence records gate/run ID, effective resource settings, sanitized
status/content-type/size/timing, cookie attributes without values, stable proof
identity comparisons, restart/instance observations and negative cases.
Record actual sign-in flow and expiry/refresh behavior, not just portal settings.
Never collect raw cookies, bearer/provider tokens, invitation URLs or publishing
secrets; screenshots/HAR exports must be sanitized before retention.

Raw local evidence belongs in the session artifacts, not source. The results
record links safe evidence and states passed, failed and unproven criteria.
No result or allowance is fabricated before execution.

### Authoring implementation notes

The retired isolated package's README (`infra\proofs\020a\README.md`) held exact
commands, target/manifest/evidence examples and browser instructions.
Verification uses management readback and explicit browser observations;
no Application Insights/workspace pair is needed for this package.
The resource-inventory limits below are upper bounds, not requirements to
provision otherwise unnecessary diagnostics.

After native-adapter publishing failures during gate 3, the user explicitly
approved switching to a pinned, proof-local official SWA CLI installation.
Its package manifest/lock and installed version/entry point are reviewed before
cloud operations; npm installation is explicit, never an automatic fallback.
Publish uses the CLI's standard production deployment and native-publisher
download/cache workflow, with no interactive login or keychain persistence.
Publishing credentials remain process-only. The earlier native-client
acquisition and failed attempts remain recorded in the results.

## Proposed resource, request and spending limits

These are draft review limits, not granted service allowances. Confirm them
explicitly before execution; failed requests and corrective repeats count.

| Limit | Proposed boundary |
|---|---|
| Resource inventory | One proof stack only: resource group, Flex app/plan, host/deployment account/container, two managed identities, one diagnostic pair, then one SWA/Front Door pair. One proof Entra registration/service principal/FIC. |
| Accounts | Existing main identity and one distinct developer-controlled non-admin guest. No bulk invites, tenant policy changes, role elevation or Emma invitation. |
| Automated fixture requests | At most 20 in gate 1, 30 in gate 2 and 60 in gate 3, including negative requests, repeats and scale-out checks. |
| Human fixture requests | At most 80 API/image/download/action requests across all gates; UI shows a counter and does not poll. Static assets and Microsoft redirects are separate from fixture requests. |
| Authentication tests | At most 12 completed sign-in attempts and 8 explicit refresh attempts; any corrective repeat consumes the same totals. |
| Delayed/load checks | At most four delayed invocations overall; at most two simultaneous fixture requests during the scale-out check. No load generator or benchmark. |
| Polling/retries | Default: no automatic fixture/sign-in retry. Separately approved gate 1 session-only stabilization permits at most three attempts per health/identity/data check, with 10/20-second backoff only for 503, within nine requests/600 seconds and the same gate allowance. No unattended run or implicit later-gate retry. Management/deployment readiness polling remains capped at 30 attempts and 600 seconds per operation; no unbounded loops. Other corrective repeats require explicit approval within remaining allowances. |
| Fixture data | At most 64 KiB per PNG, 16 KiB per JSON response and 1 KiB per action body. No uploads or application data. |
| Spending review | Proposed USD 10 incremental total proof review ceiling, including hosting, traffic/storage and diagnostics, excluding existing resources. Refresh East US/account-specific prices before approval; this is not an enforceable cloud hard cap. |
| Retention review | Decide retain/tear down after each gate. Proposed maximum 24 hours after a stopped or accepted run unless retention is explicitly extended. No automatic resource deletion. |

The [parent's pricing research](020-authentication-and-deployment.md#cost-assumptions-and-live-service-guardrails)
is an approximate baseline, not an East US quote or authorization.
Front Door costs continue while idle. Probe traffic, diagnostics, storage and
remote builds must be accounted for; request caps are not billing caps.
Readiness checks must not auto-refresh the browser or invoke delayed functions.
If cost cannot be bounded credibly, stop and review before provisioning.

## Teardown and completion

User-triggered cleanup first previews exact proof resources and directory
objects, verifies their ownership/run manifest and requires confirmation.
Delete only that confirmed stack; preserve `ai-collage-dev`, Foundry, original
photos, local/Blob projects and archived evidence. Never broadly delete by prefix
or subscription. Do not remove an existing guest tenant object merely because
its app assignment was used in the proof.

Directory cleanup is separate from resource-group deletion: identify the proof
registration/service principal/FIC and assignments to remove or explicitly
retain. Removing a Front Door profile stops its future base charges, not charges
for retained services. Report partial cleanup/errors and recheck resource state
only through user-triggered verification.

020a closes only after evidence review, explicit user acceptance and a recorded
go/change/stop decision, including unresolved compatibility, retained resources,
remaining charges and cleanup status. A failed proof can produce a useful
stop/change result, but cannot be recorded as a successful deployment.
Later application integration and production session policy require separate
briefs; do not promote fixtures or infer real ownership isolation from this proof.

## Compatibility references

Public documentation research supports the components, not their composed
deployment. Recheck relevant constraints before authoring/execution:

- [Flex hosting and considerations](https://learn.microsoft.com/en-us/azure/azure-functions/flex-consumption-plan)
  and [configuration/deployment](https://learn.microsoft.com/en-us/azure/azure-functions/flex-consumption-how-to):
  Python/Linux, memory/scale, identity-based package storage and remote builds.
- [Identity-based Functions connections](https://learn.microsoft.com/en-us/azure/azure-functions/manage-connections)
  and the [official managed-identity sample](https://learn.microsoft.com/en-us/samples/azure/azure-quickstart-templates/function-app-flex-managed-identities/):
  host/deployment identity support; do not copy obsolete scale/runtime defaults
  or redundant roles blindly.
- [Easy Auth managed-identity assertion](https://learn.microsoft.com/en-us/azure/app-service/configure-authentication-provider-aad#use-a-managed-identity-instead-of-a-secret):
  applies to workforce Functions/App Service; documented migration assumes an
  existing secret, so direct secretless bootstrap on Flex remains a proof gate.
- [Session/refresh behavior](https://learn.microsoft.com/en-us/azure/app-service/configure-authentication-oauth-tokens)
  and [assignment-required exception](https://learn.microsoft.com/en-us/entra/identity-platform/howto-restrict-your-app-to-a-set-of-users):
  existing sessions and Global Administrators need explicit tests.
- [Publishing without basic authentication](https://learn.microsoft.com/en-us/azure/app-service/configure-basic-auth-disable)
  and [SWA CLI publishing token](https://learn.microsoft.com/en-us/azure/static-web-apps/static-web-apps-cli-deploy):
  publishing auth and runtime auth are separate.
- [Origin access restrictions](https://learn.microsoft.com/en-us/azure/app-service/app-service-ip-restrictions#restrict-access-to-a-specific-azure-front-door-instance),
  [SWA manual gateway integration](https://learn.microsoft.com/en-us/azure/static-web-apps/front-door-manual)
  and [Easy Auth proxy handling](https://learn.microsoft.com/en-us/azure/app-service/overview-authentication-authorization#considerations-for-using-azure-front-door):
  service-tag plus gateway-instance controls and forwarded callbacks.
- [Functions HTTP timeout](https://learn.microsoft.com/en-us/azure/azure-functions/functions-scale#function-app-timeout-duration):
  the 230-second response limit still applies; unbounded execution settings
  and Front Door's 240-second maximum do not remove it.
