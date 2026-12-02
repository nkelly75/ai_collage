# Authentication and deployment design

**Status:** The bounded authentication/deployment phase is complete and
user-accepted through 020a-020e on 2026-12-02; see the
[parent closeout](planning/020-authentication-and-deployment.md#parent-closeout-2026-12-02).
The application is deployed with main/guest hosted workflows and direct Blob
image delivery. This document retains the original design rationale and
pre-deployment verification/handoff snapshots; statements below about pending
deployment describe those earlier checkpoints, not current operational status.
Use [architecture.md](architecture.md), the [API guide](api/README.md) and
[operator guide](infra/application/README.md) for implemented behavior.
The isolated proof's hosting, direct-host authentication and gateway gates are
user-accepted as a successful bounded proof with limitations; the
[gate 2 closeout](planning/020a_results.md#gate-2-closeout-user-accepted-learning-result)
records secretless main/guest login, authenticated fixtures, cookie attributes,
cross-origin denial and observed expiry, alongside unperformed checks.
The checker/manifest now records the accepted limited scope.
[Reduced gateway preparation](planning/020a_results.md#gate-3-preparation-completed-offline)
is complete; the user-triggered [gateway execution](planning/020a_results.md#latest-gate-3-browser-results-2026-11-30)
has deployed/finalized the proof and passed automated negative boundaries
using a pinned, proof-local official SWA CLI. Main/guest browser checks and the
repaired 60-second request have succeeded; [gate 3 closeout](planning/020a_results.md#gate-3-closeout-user-accepted-successful-proof)
records the user's successful closure, limitations and unchanged retention cutoff.
Two-worker experiments are excluded.
The proof's cloud resources and source tooling have since been
[retired](planning/020a_results.md#cloud-retirement-2026-12-02); its accepted
results remain preserved. Historical design/handoff statements below are not
current deployment status; see [architecture.md](architecture.md) and the
[planning index](planning/README.md) for implemented behavior and phase outcomes.
Real application admission/ownership and session UX were completed in
[020b](planning/020b_results.md), followed by accepted
[deployment](planning/020c_results.md),
[model-enabled workflows](planning/020d_results.md) and
[direct image delivery/renewal](planning/020e_results.md).
Historical unperformed checks remain unperformed. Phase closure is not approval
for pilot onboarding, operator data inspection, new cloud changes or live tests.

This is the living design companion to [architecture.md](architecture.md),
which describes implemented behavior. It answers what we are designing and why,
not what work is approved or how a trial is executed. The
[020 parent tracker](planning/020-authentication-and-deployment.md) holds scope,
stages, test sequencing and approval gates; granular briefs define execution,
and their results records hold evidence and accounting.
The [planning index](planning/README.md) summarizes status.

## Original goal and pre-deployment baseline

Deploy the existing React/Vite UI and Python Functions backend as a private,
explicitly permitted-user collage application. Preserve original photos,
deterministic rendering, the existing agent/application boundaries and offline
CLI/replay workflows.

The local web/API and Local/Blob persistence are implemented; bounded
[019](planning/019-storage-abstraction-and-blob-persistence.md) is closed.
Local retains its fixed development owner and developer Blob credentials.
Hosted requires explicit identity/admission configuration, owner-scoped Blob
storage and designated managed-identity service credentials; see the implemented
[configuration contract](api/README.md#local-and-hosted-authentication).
Offline checks do not establish trusted hosted ingress or service permissions.

## Original decisions and pre-deployment verification snapshot

| Area | Direction | Verification status |
|---|---|---|
| Backend | Retain Python Azure Functions Flex Consumption in East US. | Synthetic proof deployed Python 3.12/v4, 512 MiB, max1/concurrency1; real application capacity remains unverified. |
| End-user identity | Personal Microsoft accounts through the existing workforce Entra tenant, with explicit application admission. | Main and invited non-admin guest succeeded in the proof; real application admission/ownership is implemented offline, not yet deployed. |
| Browser authentication | Server-directed Easy Auth with a secure session cookie and one browser origin. | Secretless login, private delivery, logout and observed expiry succeeded in the proof; application session policy is agreed below, with enforcement to be verified in 020c. |
| Routing and static hosting | Front Door Standard with SWA Standard in East US 2 and direct Functions routing. | Composed proof passed, including a repaired full 60-second response; real application deployment remains separate. |
| Domain | Use the gateway's generated HTTPS hostname; no custom domain initially. | Gateway-only callback and forwarded-host handling succeeded in the proof. |
| HTML/JavaScript | Public generic application shell; protect all private data and operations at the API. | Implemented and exercised with mocked sessions in 020b; real gateway/SWA delivery remains 020c. |
| Ownership | Stable verified identity mapped to an owner namespace, with backend enforcement on every operation. | Implemented owner-scoped records/assets and two-owner fake-Blob checks in 020b; hosted isolation still requires main/guest acceptance. |
| Service access | Backend managed identity and least-privilege Blob/Foundry permissions. | Secretless proof host/deployment storage and Easy Auth succeeded; application Blob/Foundry identity permissions remain separate. |
| Model deployment | Reuse the existing Foundry endpoint and `gpt-5.4-mini` deployment for the hosted application; no second model deployment or Foundry resource planned. | Existing local model behavior is established; hosted managed-identity access and actual model calls remain separately verified in 020c/020d. |
| Automation | Bicep for Azure resources; thin PowerShell wrappers around supported Entra/publishing tools. | Proof deployment succeeded with recorded repairs; use it as reference, not a production evidence framework. |
| Hosted environment | One application target, `ai-collage-prod`, for initial functional testing and subsequent use; no additional hosted dev/test environment planned. | Agreed direction, not provisioning approval. Initial hosted test projects are disposable; existing development/archive data and original source photos remain protected. |
| Sessions and scaling | Platform-managed sessions; no custom session manager or Redis planned. | Proof logout, expiry and max1 readback passed; restart/scale-out correctness and production lifetime are not established. |
| Admission removal | Block new sign-ins; existing authenticated sessions may continue until their original expiry, without indefinite refresh. | Proof observed expiry and canonical refresh denial; assignment removal and encoded refresh aliases were not tested. |

## 020a findings to carry into implementation

Use the accepted proof to reduce deployment uncertainty, not as application
scaffolding. This is the technical handoff for subsequent 020 briefs; the
[results](planning/020a_results.md#gate-3-closeout-user-accepted-successful-proof)
remain authoritative for observations, chronology, budgets and limitations.

| Carry forward | Implementation reminder and reference |
|---|---|
| Service-specific regions | Keep Functions and storage in East US, alongside the existing East US model deployments; SWA uses supported East US 2. Front Door is global and API/auth traffic bypasses SWA, so this split adds no SWA-region hop between Functions and models. Check availability per service rather than relocating working resources to force one region. See the current [gateway Bicep](infra/application/bicep/gateway.bicep) and [deployment guide](infra/application/README.md). |
| Consent is not admission | The proof required only `openid profile email` identity scopes, not downstream Graph data access. Tenant policy can still require approval; invitation, app assignment and consent are separate onboarding concerns. A new permanent enterprise application needs its own appropriate grants; proof grants do not transfer. Do not solve an approval prompt by adding `User.Read` or broadening tenant policy. See [consent findings](planning/020a_results.md#post-expired-retained-log-and-guest-consent-preparation) and [guest-specific consent](planning/020a_results.md#user-approved-guest-specific-openid-consent). |
| Match registration to the actual login flow | Easy Auth used `code id_token` / `form_post`: ID-token issuance must be enabled for that flow; implicit access-token issuance stays disabled. This is not a universal requirement for every Entra app or a switch to an ID-token-only flow. See the current [directory tooling](infra/application/directory.ps1) and the [hybrid-login correction](planning/020a_results.md#user-approved-hybrid-login-correction). |
| Preserve secretless trust boundaries | Dedicated Easy Auth UAMI/federated credential and managed-identity host/deployment storage worked. Carry forward the exact assertion setting and trust relationship, not a secret fallback. End-user identity does not supply backend Azure credentials. See the current [auth Bicep](infra/application/bicep/auth.bicep), [application Bicep](infra/application/bicep/application.bicep) and [directory tooling](infra/application/directory.ps1). Application Blob/Foundry permissions have their own configuration. |
| One browser origin, direct API routing | Use gateway-only callback, Standard forwarded-proxy handling, exact HTTPS Origin and no private/auth caching. Functions ingress combines the Front Door service tag with exact FDID; SWA also restricts forwarded host. Keep SCM policy separate. See the current [gateway Bicep](infra/application/bicep/gateway.bicep) and [readback tooling](infra/application/readback.ps1). Adapt routing for the real SPA without masking API errors or missing assets with successful HTML. |
| Compatible request deadlines | The repaired fixture proved successful authenticated delivery after a full 60-second wait, bypassing SWA's 45-second API proxy. Proof gateway/Functions deadlines are examples, not application defaults or unlimited-duration guarantees. Align real workload deadlines with headroom; decide separately if asynchronous operations are needed. See [routing constraints](#proposed-request-routing) and the [fixture/browser outcome](planning/020a_results.md#remaining-browser-acceptance). Do not require worker-identification metadata for an unrelated duration check. |
| Standard, reproducible publishing | Pin the official SWA CLI locally in the chosen deployment tooling package and run its normal deploy command from outside the artifact directory. The former proof-local location is not a required application tooling location. Keep its publishing token process-only/no-keychain. Functions uses standard Core Tools publishing with basic auth off. See the current [package.json](infra/application/package.json) and [publishing tooling](infra/application/publish.ps1). |
| Explicit dependencies and state-aware recovery | Bicep origin-override rules must depend on an enabled origin, not merely its group. Inspect ARM failures/partial resources and official deployment status before another Apply/upload. Keep useful redacted diagnostics. Distinguish the fixed fixture JSON 503 from unresolved transient HTML 503s; bounded recovery is not a proven root cause or permission to replay mutations. See [deployment findings](planning/020a_results.md#deployment-findings-and-corrections), [automated boundaries](planning/020a_results.md#final-readback-and-automated-boundaries) and [repair reconciliation](planning/020a_results.md#remaining-browser-acceptance). |
| Preserve unrelated configuration | Auth, identity and application-setting changes must preserve intended runtime/deployment settings. ARM incremental mode is not property-level merging or rollback: omitted resources remain, but a redeployed resource can have properties reset. Declare intended settings coherently and read back critical values. See the current [auth template](infra/application/bicep/auth.bicep), [deployment tooling](infra/application/deploy.ps1) and [readback tooling](infra/application/readback.ps1). |
| Separate permission boundaries | Azure deployment/RBAC permissions, Entra registration/consent administration and end-user assignment/admission are different capabilities. A successful ARM deployment does not establish user access; administrator exemptions can hide admission defects. Reuse the non-admin guest for the real workflow. See the current [directory tooling](infra/application/directory.ps1), [access tooling](infra/application/access.ps1) and the [main/guest findings](planning/020a_results.md#gate-2-closeout-user-accepted-learning-result). |
| Measure server-side expiry separately | Brave's Session cookie expiry described browser persistence, not the server's authentication lifetime. Do not copy the proof's five-minute setting into production or infer its exact cutoff from cookie metadata. Apply the agreed eight-hour fixed application policy below and verify its enforcement in 020c. See [cookie observations](planning/020a_results.md#main-account-cookie-attributes) and [observed expiry](planning/020a_results.md#guest-browser-sequence-and-delay-failure). |
| Make the data lifecycle explicit | Keep storage and hosting boundaries identifiable even when both belong to one RG. Initial application test projects may be discarded, so backup systems, legacy compatibility and migrations are not initial deployment prerequisites. That does not make existing development/archived data or source photos disposable. Agree when later data becomes worth preserving before changing that lifecycle. See [application environment and data lifecycle](#application-environment-and-data-lifecycle). |

For application deployment, prefer declarative Bicep plus small, explicit
PowerShell wrappers for build/publish, directory setup and targeted readback.
Keep essential target validation, credential handling, finite waits and clear
errors. Do not transplant the proof's manifest/acceptance engine, historical
request ledger or multi-gate command framework. Deployment scripts should not
silently install tools, change authentication policy or replay paid/uncertain
application operations.

Still separate from feasibility: verified request-specific ownership across
the real workflow, cross-user project isolation, production session/admission
policy, application identity permissions, and real workload/capacity behaviour.
The proof does not remove those implementation/verification responsibilities.

## Proposed request routing

```text
Browser -> Front Door generated HTTPS hostname
              |-- pages and static assets -> SWA
              |-- /api/*                 -> Functions + Easy Auth
              +-- /.auth/*               -> Functions Easy Auth endpoints

Functions -> verified identity + admission + owner namespace
          -> existing application/storage capabilities
          -> managed identity -> private Blob / Foundry
```

API requests must bypass SWA's integrated API proxy, whose
[45-second limit](https://learn.microsoft.com/en-us/azure/static-web-apps/apis-overview#api-constraints)
also applies to linked backends. Front Door defaults to 30 seconds and
[supports an origin timeout up to 240 seconds](https://learn.microsoft.com/en-us/troubleshoot/azure/front-door/troubleshoot-issues).
Select compatible Functions, gateway and application deadlines with headroom;
do not raise application budgets merely to fit a hosting option.
Functions' documented [230-second HTTP response limit](https://learn.microsoft.com/en-us/azure/azure-functions/functions-scale#function-app-timeout-duration)
still applies despite longer function execution settings. The isolated proof
uses bounded synthetic requests; longer real operations would need a separate
asynchronous design decision.

Easy Auth owns authentication and session validation; Front Door only routes
traffic. Configure the external hostname/forwarded-host handling and Entra
callback correctly so login does not return to the direct Functions hostname.
Microsoft documents
[Easy Auth reverse-proxy considerations](https://learn.microsoft.com/en-us/azure/app-service/overview-authentication-authorization#considerations-for-using-azure-front-door).
Disable gateway caching for authentication and every private API/image response.
Configure SPA navigation fallback without converting API errors or missing
assets into HTML.

Restrict origin access to the intended gateway using supported network and
gateway-instance controls. Verify direct-host and forwarded-header behavior;
a header value alone is not proof of a trusted network path.

## Authentication, admission and ownership

Use a tenant-specific Entra application configuration. Inspect the developer's
existing tenant identity before creating or inviting anything. New personal
Microsoft accounts are invited as guests and explicitly granted app access.
Tenant membership or successful sign-in alone must not grant admission.
Entra's assignment-required setting exempts Global Administrators; explicit
backend admission and a distinct non-admin test account are still necessary.
The agreed application mechanism is Entra app assignment plus a configured
backend allowlist of stable tenant/object identities, without an admin UI or
a directory lookup on each request.

The API obtains verified platform claims only through its protected ingress,
checks application admission, and derives a stable owner identity, such as the
verified tenant/object identifier pair. Email is display information, not the
ownership key. Reject missing, invalid or ambiguous identity information.

For every project operation, select storage under that derived owner. A client
may supply a project ID, but cannot select another trusted owner. Cover listing,
uploads, reads, prompts, operations, history, source selection, original photos,
thumbnails and downloads. Validate references remain within authorized storage.
Private Blob paths organize data; server-side checks enforce isolation.
Per-project Azure RBAC is not required.
Ownership is strictly creator-only: no sharing, transfer or administrator
override. Foreign-owned resources use the same not-found response as unknown
resources, without searching another owner's namespace to disclose existence.

The backend managed identity has service permissions; end users do not need
Azure resource or directory administration roles. Using the developer's main
account for collage access must not inherit administrator privileges or cause
backend service calls to use that user's Azure credentials.

Require deployment authentication and fail explicitly if the local bypass is
enabled. Preserve a clearly separate offline development mode. Cookie-based
mutations need CSRF protection; verify platform behavior and cover all supported
mutation methods rather than assuming cookies or CORS provide it.

## Browser experience

Anonymous visitors can load the generic shell and a "Sign in with Microsoft"
action, but receive no private data and cannot start uploads or model work.
The shell and published assets must contain no service credentials or private
project content. Hiding controls is not an authorization check.

Sign-in navigates through Easy Auth to Microsoft, uses the personal account's
normal authentication, and returns to the gateway UI with an authenticated
cookie. An existing Microsoft session may shorten the flow. Newly invited guests
may first need to accept the tenant invitation/consent; this can be completed
using the invitation email.

Entra may reject a nonmember/unassigned account on a Microsoft-hosted page.
If authentication succeeds but application admission fails, show an
"Access restricted" state explaining that the app is invitation-only, with a
"Use a different account" action. Do not loop rejected users through sign-in.

Distinguish unauthenticated/expired sessions from authenticated-but-denied
access. API requests should fail as API responses, not successful HTML login
pages. Clear private UI state when access is lost; offer reauthentication without
automatically repeating a paid or uncertain mutation.

A valid app session permits normal API, image and download requests through
the same origin. The proof demonstrated delivery, logout, observed expiry and
canonical refresh denial; application policy is agreed below, not yet verified.
No custom browser token store or distributed session cache is planned.

The user agreed the following application session policy on 2026-11-30:

- Fixed eight-hour lifetime from authentication; activity does not extend it.
- No separate idle timeout.
- No automatic application-session renewal; disable session refresh with zero
  refresh grace. After expiry, require sign-in again.
- Removing access blocks new sign-ins; an existing session may retain access
  until its original expiry, at most eight hours after authentication. Reject
  immediately when the backend admission check knows the user is denied; do
  not promise immediate detection of an Entra assignment change.
- Logout ends the current browser's application session, without promising
  logout across all devices or Microsoft services.

Microsoft's own sign-in session may make reauthentication quick, but must not
bypass application admission. Expiry preserves saved work, clears private UI
state and offers sign-in without automatically replaying uploads or model
requests. Clear unsent text and unsubmitted photo selections rather than keeping
drafts across expiry. After reauthentication, interrupted work uses manual
**Check status**, not automatic operation recovery; ordinary saved-project
reads may restore content but must not continue generation or repeat mutations.
Warn on explicit logout only when drafts, unsubmitted selections or
running/uncertain operations exist, explaining draft loss and that logout is
not server cancellation.
Application implementation follows the [020b brief](planning/020b-application-authentication-and-ownership.md)
and verify the fixed deadline,
refresh denial and access-removal behavior in 020c. This is an agreed policy,
not a claim that the deployed application already enforces it.

OpenID consent is separate from admission/assignment. In the isolated proof,
the main account consented to `openid profile email`, and the user subsequently
approved those same identity scopes for the guest only. No tenant consent policy
or downstream Graph data scope was added; see [020a results](planning/020a_results.md).

## Automation and lifecycle

Bicep should describe Azure resources, managed identities, role assignments,
routing, Easy Auth settings and origin restrictions. Building/publishing UI and
Functions packages is a separate deployment step. Entra registrations, enterprise
application assignment and invitations require suitable directory permissions,
separate from Azure resource deployment permissions. For 020c, use small
PowerShell wrappers around Azure CLI/Microsoft Graph rather than introducing
the Graph Bicep extension.

The [020c brief](planning/020c-real-application-deployment.md) records the agreed
three checkpoints and approval boundaries. The prepared
[application tooling](infra/application/README.md) uses one
non-secret configuration under `infra`, deterministic names and
recorded permanent registration IDs, not repeated terminal environment setup
or proof-style lifecycle state. Initial Functions capacity is 2 GiB, maximum
one instance and HTTP concurrency one, subject to supported platform settings.
Start ordinary testing with eight-hour sessions; only afterward use a temporary
30-minute configuration, then restore and read back the normal policy.
Costs are controlled through scope/capacity and reviewed afterward, not tight
proof-era spending/request ceilings. These are decisions, not deployed facts.

Authorized [020b afterthoughts](planning/020b_results.md#authorized-afterthoughts-guests-and-coherent-logging)
add a guest-ID array (still only the established guest), safe single-record JSON
application events, and offline monitoring declarations. Functions uses its host
managed identity with workspace-based Application Insights; Front Door access
logs use IP/URI scrubbing. Four-day analytics/total **table** retention is the
target, not the workspace's 30-day bootstrap default. Real ingestion, JSON
parsing, scrubbing and effective retention remain deployment checks; see the
[operator guide](infra/application/README.md#coherent-logs-and-short-retention).

Prefer the documented [Easy Auth managed-identity client assertion](https://learn.microsoft.com/en-us/azure/app-service/configure-authentication-provider-aad#use-a-managed-identity-instead-of-a-secret)
for the workforce provider: a dedicated user-assigned identity trusted by the
Entra registration through federation. Direct secretless bootstrap on Flex
succeeded in 020a; do not silently substitute an ID-token-only flow or client
secret. Managed-identity host/deployment storage also succeeded in the proof.
No Key Vault is currently selected.

Runtime and publishing credentials are separate: the documented SWA CLI path
uses a publishing token. Retrieve/use it only during authorized publishing,
without source/log/output or persistent credential storage. Verify publishing
with Functions basic authentication disabled and application origins restricted.

### Application environment and data lifecycle

Use one intended hosted application environment in `ai-collage-prod`, including
initial functional testing. No additional permanent Azure dev/test environment
is planned; local/offline development and tests remain useful. Resource names,
parameters and the exact deployment scope belong in the next approved brief.

Initial collage test projects in that environment, including their imported
copies and derived assets, may be cleared or recreated while functionality
settles. Do not make backups, backwards compatibility or data migrations a
prerequisite for that initial rollout. Keep hosting/storage boundaries explicit
without requiring separate resource groups solely to protect disposable test
data. Before relying on the environment for valued ongoing projects, revisit
which data must survive deployment or teardown.

This permission does not apply to existing development resources, local/Blob
projects, archived evidence or original source photos. Any destructive operation
must still have an explicit, reviewed target and scope; a possible later
clean-redeployment exercise is not an instruction to delete resources now.
Identify Entra configuration to retain or remove separately: resource deployment
or RG deletion does not clean up directory objects or stop unrelated charges.

## Unresolved design questions

| Area | Decision still needed |
|---|---|
| Functions hosting | Validate/deploy the agreed 2 GiB, one-instance/concurrency-one East US Flex starting point and compatible deadlines; establish behaviour under the actual workload. |
| Trusted ingress and routing | Apply the proven gateway controls to the real SPA/API and confirm error/fallback behaviour. |
| Identity and admission | Deploy the 020b-implemented identities, stable owner keys and admission enforcement; verify real trusted ingress and cross-user isolation. |
| Browser sessions | Implement the agreed fixed eight-hour/no-renewal policy and denied-access UX; cover CSRF across real mutation methods. Verify lifetime, refresh denial and removal in 020c; restart/scale-out remain untested by the bounded proof. |
| Service credentials | Configure application Blob/Foundry permissions and permanent registration/consent using proven secretless patterns; keep publishing credentials separate. |
| Operations | Implement thin standard deployment wrappers, useful safe diagnostics and an explicit retained-data/directory lifecycle. Earlier transient HTML 503s remain unexplained. |

[020](planning/020-authentication-and-deployment.md) tracks how these questions
will be resolved through gated work. The
[020a brief](planning/020a-hosting-and-authentication-proof.md) records exact
fixtures, browser steps, request durations, limits and execution gates.
The parent retains overall test sequencing and baseline pricing;
[020a results](planning/020a_results.md) holds accepted evidence and limitations.
Neither proof acceptance nor this handoff authorizes application deployment.

## Alternatives and exclusions

Separate-origin bearer-token delivery was considered but is not the first
approach: private image/download handling adds browser work. SWA's integrated
API routing conflicts with current model-request budgets. App Service hosting
was considered but is not selected; retain Functions.

Protecting SWA HTML with Functions' Easy Auth is not automatic. It would require
another authentication integration or an authenticated static-serving path.
Cookie presence checks at Front Door are not valid authentication. Public shell
delivery is the chosen simplification.

No custom domain, Redis, custom session manager, collaborative project roles,
per-project Azure RBAC, direct SAS delivery, model/engine rewrite or performance
optimization is included in this direction. Future changes require their own
scope and approval.

Detailed pricing assumptions and approval/accounting belong in the
[020 tracker](planning/020-authentication-and-deployment.md) and future proof
brief/results, not in the implemented architecture.
