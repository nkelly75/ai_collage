# 020c: Real application deployment

**Status: Complete and closed with explicit user acceptance and limitations.**
On 2026-12-01 the user authorized applying HTTP concurrency **16 with one
instance** and closing 020c without another load-test campaign. The setting is
applied; protected configuration is unchanged. Resources, sign-in and the real
Functions/SWA code are deployed; configuration/anonymous boundaries and
application telemetry were verified during the phase. See the
[closeout](020c_results.md#020c-closeout-user-accepted-deployment-with-limitations)
and [operator guide](../infra/application/README.md).

Intermittent image delays/503s and the unresolved pre-invocation
admission/dispatch behavior are accepted temporary limitations, not a proven
fix at 16. Remaining hosted main/guest acceptance and temporary shortened-session/
guest-removal checks were not completed and are not represented as passes.
The user accepts closure without those additional checks. Models remain
disabled; 020d needs separate scope and approval. Keep diagnostics through
020d, and revisit short-lived SAS direct image delivery after model-enabled
functionality. No UI queue/retry implementation or two-instance trial is included.
Do not stage, commit, push or change branches on the user's behalf.

## Outcome and prerequisites

Deploy the existing React/Vite UI and Python Functions application as a private,
usable, model-disabled service in **`ai-collage-prod`**. Establish real trusted
ingress, service permissions, owner isolation and session-policy enforcement,
then obtain the user's main/guest browser acceptance.

[020a](020a_results.md#gate-3-closeout-user-accepted-successful-proof) established
the hosting/authentication arrangement with recorded limitations.
[020b](020b_results.md) is complete and user-accepted, including its model-free
local smoke check. Its application admission, owner-scoped persistence and
session UX are the implementation baseline, not a substitute for hosted checks.
Use the [living design](../auth-deploy.md) and its
[technical handoff](../auth-deploy.md#020a-findings-to-carry-into-implementation)
instead of re-creating proof infrastructure or repeating its evidence.

Keep the current project/head version 4 and layout format 3. Preserve original
photos, existing development/archive data, local CLI/replay and local web usage.
No migrations, compatibility layer, model/renderer redesign or second frontend.

## Checkpoints and approval boundaries

These are three sections of one phase, not new subphases, script-enforced gates
or a persistent approval/state framework.

| Checkpoint | Work and completion criteria | Approval boundary |
|---|---|---|
| 1. Prepare offline | Author configuration, Bicep, directory/publishing/session scripts and documentation. Verify packaging and configuration offline. Present the concrete target, resources/roles, command sequence and proposed acceptance checks. | Implementation authorized and package prepared for review; see results. Stop here for user review; completion does not authorize cloud access. |
| 2. Deploy and reconcile | After authorization, inspect the exact target and run Azure what-if; review the actual changes before applying. Configure directory/resources, publish the real packages and read back critical settings. Establish basic main-account functionality with eight-hour sessions. | Cloud discovery/what-if requires explicit approval. Review the real preview with the user before provisioning; approval may initially cover preview only. Once changes are approved, normal in-scope repairs/reruns need not prompt repeatedly. |
| 3. Hosted acceptance | Complete automated model-free boundaries and user-led main/guest browser checks. Only after basic functionality is satisfactory, exercise temporary shortened-session checks. Restore/read back production settings and record the user's acceptance. | The deployment/test approval must include the specified temporary policy/guest-access changes. User-led sign-in/consent and final acceptance remain human steps. |

An offline deployment plan is not an Azure what-if result. Neither an approved
specification nor successful offline checks implicitly permits provisioning,
directory inspection/changes, publishing, live storage calls or service tests.
Surface unexpected scope, permissions or capacity needs rather than widening
approval. Approval of 020c does not authorize 020d, proof housekeeping or deletion.

## Agreed target and capacity

| Area | Selected direction |
|---|---|
| Environment | One intended application environment, `ai-collage-prod`; no additional hosted dev/test environment. Use the existing tenant/subscription once explicitly confirmed. |
| Hosting | Python 3.12/v4 Functions Flex Consumption in East US; SWA Standard in East US 2; Front Door Standard with its generated HTTPS hostname. No custom domain. |
| Capacity | 2 GiB Functions memory, maximum one instance, HTTP concurrency 16 applied and read back, no always-ready instances. The original deployed value was 1; controlled-trial and six-photo evidence at 4 stays in results. Overflow behavior is an accepted limitation, not proven fixed. No two-worker experiment or performance project. |
| Storage | Separate host/deployment and private application storage responsibilities, with least-privilege managed-identity permissions. A fresh application account/container/namespace, not the development account or proof data. |
| Identities | Dedicated Easy Auth user-assigned managed identity/federation, host/deployment identity, and designated application workload identity. End-user identities never supply service credentials. |
| Users | Main object ID plus an array of existing approved guest object IDs in the configured tenant. The committed array still contains only the established non-admin guest. No new invitation, Emma onboarding or additional user grant by default. Target one explicitly selected guest for removal checks, preserving all others. |
| Model | Existing `https://nkfoundry26.openai.azure.com/openai/v1/` and `gpt-5.4-mini`. Grant narrowly scoped workload-identity access to that existing resource during 020c; do not change the service/model deployment. |
| Live work | `AI_COLLAGE_LIVE=0` throughout 020c, including after repair or policy changes. Zero model inference calls; no paid model preflight. |
| Sessions | Normal eight-hour fixed lifetime, zero refresh grace, no automatic renewal or separate idle timeout. Start deployment and ordinary acceptance with this policy. |
| Monitoring | User-approved 020b afterthought: workspace-based Application Insights for coherent application JSON/Functions results and scrubbed Front Door access logs. Managed-identity ingestion, restrained collection, four-day analytics/total table-retention target after ingestion; no new Python exporter/framework or tight ingestion cap. |

Retain the scoped browser/Python diagnostics through 020d. Any later hiding or
disabling, especially of visible UI extras, must be reversible and
configuration-driven; no such controls or automatic phase-boundary removal
are implemented or authorized by this retention decision.

The Foundry role assignment is an explicit exception to the application's RG
boundary: identify its existing resource scope and minimum supported inference
role in checkpoint 1, and verify the exact target under cloud authorization.
Do not grant subscription-wide access or modify existing grants. Configuration/
role readback establishes preparation, not successful model inference; actual
model requests remain separately approved 020d work.

Resolve the exact names, tenant/subscription/user IDs, existing Foundry resource
ID, runtime paths, roles and compatible request deadlines in the offline
package before requesting deployment approval. Do not guess missing IDs or
perform implicit cloud discovery to fill them.

## Maintainable infrastructure and configuration

Use an application deployment folder such as **`infra\application`**, separate
from the accepted `infra\proofs\020a` package and existing development storage
deployment. Its README is the runnable operator guide. Reference the proof's
working settings; do not import its runtime helpers or change its artifacts.

### One committed configuration

Use one non-secret JSON configuration file, proposed
`infra\application\prod.json`, as the normal entry point for the scripts.
It contains subscription/tenant IDs, approved object IDs, RG/regions, naming
inputs, application storage settings, existing Foundry target and normal
eight-hour policy and short telemetry-retention target. Stable names are explicit or derived deterministically from
these inputs; no new random environment on each run.

Scripts default to this file independent of the terminal's current directory.
Arguments can select a config or make documented narrow overrides. Print the
effective target and overrides; reject unknown/malformed settings. Avoid
required terminal environment-variable setup, hidden precedence and duplicate
hand-maintained settings in Bicep parameter files. Derive and pass the
application settings from this source, matching the implemented
[Hosted configuration contract](../api/README.md#local-and-hosted-authentication).
Transient process environment use inside wrappers is acceptable; restore it.

Azure deployment outputs supply generated resource IDs/hostnames. After initial
Entra creation, record the application/client and enterprise-application object
IDs in the configuration for later runs, without staging or committing it.
Preserve created identifiers if a later step fails: record/print non-secret IDs
as soon as they exist, so rerunning does not create duplicates. Verify explicit
IDs and ownership/tenant before updates; a matching display name alone is not
authority to adopt or modify an application. No proof-style manifest or ledger.

Identifiers and endpoints can be committed; access tokens, publishing tokens,
cookies, client assertions and credentials cannot. Do not create a client
secret, persistent token cache or browser service credential.

### Small scripts with distinct jobs

| Component | Responsibility |
|---|---|
| Bicep | Azure resources, managed identities, scoped RBAC, routing, Easy Auth/settings, session policy and origin restrictions. Keep module boundaries only where deployment order or responsibilities justify them. |
| Directory PowerShell | Use Azure CLI/Microsoft Graph for the permanent Entra application, enterprise application, federation and approved user assignments. No Graph Bicep extension required. Repeatable targeted updates, not a directory-management framework. |
| Deployment PowerShell | Validate the explicit tenant/subscription/targets; invoke standard what-if/apply and targeted readback. Do not change the user's default Azure subscription or silently log in/install tools. |
| Publishing PowerShell | Build/package/publish the real UI/API through standard tools, keeping artifact paths independent of cwd and preserving deployed configuration. |
| Session configuration | A narrow documented update path reusing the declared auth configuration, with an explicit temporary duration override. No UI/API rebuild or full resource redeployment just to change lifetime. |
| Log retention | After actual ingestion materializes required tables, narrowly PATCH and read back analytics and total retention on present telemetry tables. Workspace bootstraps at 30 days; target 4-day overrides, no precreation of AzureDiagnostics, silent fallback or purge. |

No giant action dispatcher, gate engine, request-reservation counters, approval
ledger, package-hash lifecycle or generalized evidence framework. Retain useful
target validation, finite waits, safe diagnostics and explicit errors.

Pin the official SWA CLI in the application tooling package. Run its normal
deploy command outside the static artifact directory; publishing tokens remain
process-only/no-keychain. Functions publishing keeps basic authentication off.
Check prerequisites rather than silently installing global tools or changing
Python environments. Small local deployment-tool dependencies/lockfiles belong
in the reviewed offline package; installation remains subject to existing
repository approval rules.

Document bootstrap order: provision the required identities/origins, configure
the Entra registration/federation and generated gateway callback, apply final
auth/routing settings, then publish/read back. Any intermediate state must
remain closed to private application access. Document commands and recovery
for partial bootstrap; do not temporarily expose the application anonymously.

## Deployment correctness and trust

Package the real `api` entry point plus shared `ai_collage` code and production
dependencies, not the local virtual environment, test/proof entry points,
development settings, photos or repository history. Verify imports, Linux
runtime paths, writable scratch use and the production Hosted UI bundle.
Do not copy the backend into a second maintained implementation.

Use the standard Core Tools remote Linux build to install production Python
dependencies from the staged requirements files; do not upload the Windows
virtual environment. `api\requirements.txt` includes
`-r ../requirements-agent.txt`, which in turn includes `-r requirements.txt`
for the root engine requirements. Uploading only the current `api` directory
would omit those dependencies' manifests. The packaging step must make this
entire include chain resolve inside the deployment build context, with the
Functions entry point/host configuration at the required package root.
Generate any staging-specific requirements arrangement from the existing
manifests, rather than maintaining a second dependency list. Check the staged
include paths offline in checkpoint 1; verify remote build success and deployed
imports in checkpoint 2 without model calls.

Route static assets/pages to SWA and `/api/*` and `/.auth/*` directly to
Functions. Avoid SWA's integrated API proxy. Align gateway/Functions deadlines
with existing application-stage budgets and documented platform ceilings,
including response/publication headroom; do not increase model budgets.
Check gateway upload limits against the application's documented limits.
Resolve any incompatibility explicitly, not by silently truncating uploads or
claiming unsupported end-to-end capacity.

Use gateway-only callbacks, correct forwarded-host/Host handling, TLS and no
private/auth caching. Functions ingress combines supported Front Door network
restrictions with the exact gateway FDID; a caller-supplied header alone is
not trust. Keep SCM publishing restrictions separate. Restrict SWA origin access
as in the proven arrangement. SPA fallback must not turn API/auth failures or
missing assets into successful HTML.

Easy Auth must authenticate the principal before the adapter consumes it.
Verify anonymous requests and spoofed principal/forwarding headers cannot
bypass admission, including via direct origins. Preserve exact mutation Origin,
no permissive credentialed CORS, private no-store headers and protected native
image/download delivery. Read back Hosted mode and ensure no Local bypass.

The permanent registration uses tenant-specific authentication,
assignment-required admission and only necessary identity consent. Preserve
the proven `code id_token` flow's ID-token issuance setting with access-token
implicit issuance disabled. Invitation, assignment, consent and backend allowlist
are separate. Grant appropriate consent only for the approved users/scopes;
no tenant-wide policy relaxation, `User.Read` workaround or new directory role.
Application allowlist checks must still deny unlisted administrators.

Keep intended runtime, identity, publishing and application settings coherent
across reapplication. Incremental ARM is neither rollback nor property-level
merging. Inspect partial deployment state before a repair; do not blindly rerun
publication or replay uncertain application mutations. Never fall back to keys,
SAS, developer credentials or a secret to get past a deployment failure.

## Verification and user acceptance

### Offline package

Use existing Bicep validation, PowerShell/config tests, fake transports and
application/UI suites as appropriate. Do not add a test framework solely for
deployment. Check configuration validation/defaults, target propagation,
directory rerun/partial-failure handling and absence of secrets. Verify a
production Hosted build and importable Functions artifact, preserving local
development. Record checks actually run; offline compilation is not cloud
availability, what-if, token-acquisition or permission evidence.

### Hosted boundaries and browser workflow

Automate model-free API/routing/isolation checks where practical, followed by
simple user-led main and guest browser steps. User sign-in/consent is a human
step, not permission to collect passwords/cookies. Prefer ordinary UI actions;
no cryptic browser-console instructions or production impersonation endpoints.

| Boundary | Required outcome |
|---|---|
| Public shell/routing | Anonymous generic UI loads; deep links/assets work as intended; private API/images remain denied; API/auth errors and missing assets do not become successful SPA HTML. |
| Admission/ingress | Main and established guest admitted only through the intended trust boundary. Direct-origin/header-spoof attempts fail; missing/invalid identity and backend denial are distinct. Read back assignment-required and exact backend allowlist; use 020b offline evidence for identity cases unavailable as approved live accounts. |
| Operational logs | Verify real authenticated Functions ingestion and `parse_json(AppTraces.Message)`, generated request correlation, Front Door access records and effective IP/URI scrubbing. After required tables materialize, apply/read back four-day analytics and total retention; the 30-day workspace bootstrap is not the accepted short-retention outcome. Do not equate retention shortening with immediate erasure. |
| Projects/storage | Each user creates, lists, reopens and refreshes a fresh project with original photos. Persistence survives a controlled backend restart, without Local authoritative fallback or credential-chain fallback. |
| Isolation | Use distinct originals and the same project ID under both users. Lists/content remain separate. Foreign identifiers behave like unknown identifiers and never expose/mutate the other owner's data, including photo, operation and proposal routes. |
| Private delivery | Original photos use protected same-origin requests; check headers and unauthenticated/foreign denial. Verify previews/thumbnails/PNG delivery using a narrowly scoped deterministic model-free test project if needed, never enabling model calls or importing archived projects. Identify any seeded data separately from user-created evidence. |
| Service access | Actual project storage uses the designated workload identity and scoped grants. Read back host/auth/workload identity bindings and existing Foundry grant; do not claim model access from a role assignment alone. |
| Logout/account switch | Saved work persists; private views/files/drafts clear on access loss, logout warning appears only for unfinished work, and changing accounts cannot reveal the previous user's content. |
| Model-disabled state | UI/API report model work disabled; interpretation/generation cannot dispatch inference. Repairs/session changes preserve `AI_COLLAGE_LIVE=0`. Do not send chat prompts as a live test. |

Any deterministic seed helper must be small, explicitly targeted to fresh 020c
test data, reuse current renderer/storage contracts and remain operator-side.
Do not ship a test-login, seed or scripted-model route in the public application.
Do not claim real hosted generation/recovery has passed from seeded previews;
those workflows remain 020d. Document any unexercised boundary honestly.

### Session verification after basic functionality

Start with **eight hours**, not an accelerated proof deadline. Once ordinary
main/guest usage is satisfactory, apply an explicitly visible **30-minute**
temporary lifetime through the narrow configuration path. The committed normal
default stays eight hours. Do not shorten further without agreement.

Read back the effective policy, then establish fresh sessions; changing a
setting does not establish how existing cookies are affected. Record sign-in/
observation times and use ordinary requests around expiry. Verify activity
does not indefinitely renew the session, canonical refresh and relevant
encoded-path bypass attempts cannot renew it, and expired API/image requests
lose access. A quick Microsoft reauthentication is not necessarily a failure:
distinguish a newly authenticated session from refresh of the expired one.

Using only the established guest, test assignment removal separately from
backend allowlist removal. New sign-ins must be denied after assignment removal
has taken effect; existing sessions may continue only until their original
expiry. Known backend denial must affect subsequent requests once configuration
is effective. Allow normal propagation time with finite, explicit observation;
do not grant broader consent or weaken checks to hide a failure.

On access loss, verify private UI/draft/file cleanup and safe reauthentication.
No exact-deadline idle-page clearing is promised. Do not start a model operation
to test interrupted recovery: retain 020b's scripted evidence and defer real
hosted model interruption to 020d.

Restore guest assignment/allowlist and **eight-hour, zero-refresh-grace policy**;
read back critical settings and verify fresh main/guest sign-ins. Prioritize
restoration even if a test fails; report an unsuccessful restore as an unresolved
blocker. Do not leave shortened settings or removed access as the default.

A shortened-session observation plus eight-hour configuration readback is not
an observed eight-hour session. Record these as distinct evidence; no mandatory
eight-hour browser vigil or automatic phase closeout.

## Cost, recovery and data guardrails

Be flexible and pragmatic: control cost through the approved resource scope,
single-instance starting capacity and disabled model work, not tight monetary
cutoffs, proof-era expiry deadlines or request counters interrupting useful work.
Normal deployment repairs and model-free checks can proceed within approval;
review actual costs afterward, acknowledging reporting lag and ongoing base fees.
Do not claim a precise whole-application quote or hard billing cap.

Unexpected paid services, substantial capacity increases, model calls and scope
expansion require separate approval. Finite command/network waits and explicit
failure reporting remain necessary; flexibility is not an unbounded retry loop.
Stop repeated unchanged failures, preserve useful redacted diagnostics and
repair the relevant declaration/package rather than layering workarounds.

Initial hosted test collage data is disposable, not a backup/migration project.
Destructive actions still require an explicit reviewed target; do not delete the
RG or existing development/archive/source data. No fresh-redeployment exercise,
resource cleanup, proof-retention extension or accepted-proof modification is
included. Directory objects live outside the RG and have a separate lifecycle.
Do not silently remove them or assume RG deletion removes their configuration.

## Results, documentation and closeout

Update the application deployment README with prerequisites/permissions,
configuration fields, exact bootstrap/preview/apply/publish/readback/session
commands, partial-failure recovery and safe diagnostics. Keep implemented
package/persistence responsibilities current in [architecture](../architecture.md)
and operator-facing guides as deployment tooling lands. Keep future intentions
and phase accounting out of implemented architecture.

Create `020c_results.md` only when work is performed. Record actual targets,
offline checks, deployed/read-back state, repairs, safe evidence references,
main/guest results, session restoration, limitations and the later cost review.
Do not duplicate raw proof logs or treat unperformed checks as passes.
Link it from this brief, the [020 tracker](020-authentication-and-deployment.md)
and [planning index](README.md).

020c is ready for acceptance when the repeatable application package is deployed,
the agreed model-free boundaries and user-led workflows are satisfactory,
temporary changes are restored and outstanding limitations are explicit.
**Only user acceptance closes 020c.** Hosted model calls, real conversation/
generation/history/recovery acceptance and Emma's pilot remain separately
bounded 020d work. Optional operational tuning or clean redeployment remains
separately approved 020e work.
