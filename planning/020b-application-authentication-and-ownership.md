# 020b: Application authentication and ownership

**Status:** **Complete and closed with explicit user acceptance on 2026-12-01.**
Implementation followed the user's planning commit and switch to
`nkelly/web-deploy`. [020b results](020b_results.md) record offline verification,
the successful user-led model-free local smoke check and acceptance.
Hosted enforcement and live model work remain separately gated in 020c/020d.
Do not stage, commit or change branches on the user's behalf.

After this baseline acceptance and 020c checkpoint-1 preparation, the user
separately authorized guest-array support and coherent structured logging as
020b afterthoughts, including offline monitoring declarations and a four-day
retention target where supported. See the [separate afterthought record](020b_results.md#authorized-afterthoughts-guests-and-coherent-logging).
That extension does not authorize cloud execution or inherit user acceptance
from the original closeout.

## Outcome and boundaries

Make the real Functions API and React UI ready for the authenticated deployment
described in [auth-deploy.md](../auth-deploy.md), using the accepted
[020a technical handoff](../auth-deploy.md#020a-findings-to-carry-into-implementation).
Replace fixed development ownership with verified request-specific ownership
throughout the existing workflow, while retaining local/offline development.

020b implements and verifies application behavior **offline**, followed by a
short user-led local smoke check after the automated work. It does not
establish that Azure trusts the right ingress, enforces session deadlines or
grants the right service permissions. [020](020-authentication-and-deployment.md)
assigns real deployment, platform/session enforcement and main/guest model-free
acceptance to 020c; bounded hosted model work and pilot acceptance belong to 020d.

No Azure/Entra discovery or changes, resource provisioning, what-if, publishing,
live Blob/model calls, new hosted environment, proof-retention changes or data
deletion are authorized. Do not modify the accepted proof package. Reference
its working patterns without importing its fixtures or lifecycle framework.
The user's implementation approval covers this offline scope only.

## Agreed behavior

| Area | Decision |
|---|---|
| Admission | Entra app assignment plus a configured backend allowlist of stable tenant/object identities. No admin UI or directory lookup on each request. Entra's administrator exemption must not bypass backend admission. |
| Ownership | Strict creator-only access. No sharing, transfers or administrator override. Email/display-name changes do not change ownership; a replacement Entra object is a different owner. |
| Resource disclosure | Another owner's project or asset returns the same not-found behavior as an unknown resource. An authenticated identity denied application admission instead receives access restricted. |
| Session policy | The agreed [fixed eight-hour policy](../auth-deploy.md#browser-experience): no separate idle timeout, automatic renewal or refresh grace. New sign-ins are blocked after removal; an existing session may remain until its original expiry. Known backend denial takes effect on subsequent requests using the updated configuration. |
| Expiry/access loss | Clear private workspace state, unsent text and unsubmitted photo selections. Explain that saved work remains safe; do not retain drafts in browser storage. |
| Recovery | Manual **Check status**, not automatic operation recovery after reauthentication. Never automatically repeat an upload, interpretation, generation or selection mutation. |
| Explicit logout | Warn only when unsent text, unsubmitted photo selections or running/uncertain operations exist. Signing out discards local drafts and does not cancel server work. Otherwise sign out immediately. |

Session removal does not require polling Graph or immediate detection of an
Entra assignment change. Logout covers the current browser's application
session, not all devices or Microsoft services. Platform enforcement is a 020c
acceptance requirement, not a result an offline mock can establish.

## Starting seams and proposed code boundary

| Current seam | Required change |
|---|---|
| [HTTP adapter](../api/function_app.py): local Host/Origin checks and request dispatch | Resolve execution mode, trusted identity, admission and mutation Origin before storage access or application work. Add a small session-info endpoint for UI bootstrap. |
| [Storage factory](../api/storage_config.py): recorded development target, CLI credential and namespace | Select explicit Local/development or Hosted configuration and pass one immutable owner context into request-scoped project/conversation storage. Hosted Blob access uses managed identity. |
| [Project metadata](../ai_collage/engine/models.py), [ProjectStore](../ai_collage/engine/projects.py) | Replace the fixed owner literal with a validated owner contract and an explicitly scoped store. Preserve the CLI's local development owner and deterministic behavior. |
| [Blob storage](../ai_collage/storage/blob.py): fixed-owner prefix and completion head | Scope every key/list/head/lease/record/asset to the resolved owner and validate saved ownership against that scope. Preserve publication and concurrency semantics. |
| [Model provider](../ai_collage/agent/provider.py) | Reuse the existing Foundry endpoint and `gpt-5.4-mini` deployment. Allow the hosted path to use explicit managed-identity credentials without changing prompts, models, reasoning, budgets or dispatch/recovery logic. Preserve local credential behavior; no new model deployment or provider framework. |
| [API client](../web/src/api.ts), [App](../web/src/App.tsx) | Add session-aware bootstrap and access states; hosted requests and native image/download delivery use the same origin and cookie session. |
| [Workspace](../web/src/RealWorkspace.tsx), [conversation hook](../web/src/useConversation.ts) and setup | Integrate auth-loss cleanup, conditional logout warning and manual status recovery; reuse existing saved-operation and uncertain-create behavior. |

Keep identity/platform interpretation in the HTTP adapter/configuration boundary.
Engine and storage code receive a validated owner key, not Easy Auth headers,
cookies or Entra administration responsibilities. Do not add a generic tenancy
framework, second renderer, second conversation implementation or custom session
manager. Shared backend code remains usable by CLI/replay without Azure imports
or credentials on the offline path.

## Identity, admission and request trust

Use the protected Easy Auth principal as the hosted identity source. Header
decoding is not authentication: 020c must ensure Easy Auth validates sessions,
client principal headers cannot be spoofed through ingress, and direct origin
access cannot bypass the intended gateway. A matching forwarded header alone
is not proof of a trusted network path.

Implement a bounded parser for the proven AAD principal shape, including the
observed tenant/object claim aliases. Require one unambiguous valid tenant and
object identity and the expected provider/tenant; reject malformed, oversized,
missing or conflicting identity data. Non-identity multi-valued roles/groups
must not be mistaken for duplicate identity claims. Do not accept identity from
email, request bodies, query parameters, arbitrary owner headers or a browser JWT
decoder. Do not add custom JWT verification alongside Easy Auth.

Validate backend allowlist configuration separately from untrusted requests.
Missing/malformed Hosted configuration fails explicitly; it must not become an
empty project list, anonymous session or local-owner fallback. Check admission
on every private request, including image and download requests, before
constructing owner storage or dispatching work. No Graph lookup is needed.
Changing configuration may recycle a worker; no instant multi-worker propagation
guarantee is claimed.

Proposed HTTP distinctions: absent/invalid authentication is 401; a valid
identity outside the permitted tenant/allowlist is 403; missing/foreign-owned
resources for admitted users are 404; invalid server configuration is an
explicit server error. Use stable application error codes and the existing safe
error envelope. The UI must also handle empty/non-JSON platform 401/403 responses
without displaying raw HTML or treating login redirects as successful API data.

### Stable owner and persisted contracts

Propose one deterministic filesystem/Blob-safe owner key derived from the
canonical verified tenant/object pair, using a fixed application-domain prefix
and full SHA-256 digest. Do not reuse the proof's truncated `020a` marker.
Owner keys are internal authorization context, not a browser-selectable field
or a service credential. Keep the existing namespace as an environment/storage
partition; it must not stand in for per-user ownership.

Scope project preparation, imported-photo storage, listing, reads, operations,
attempts, preferences used at creation, history, Current collage, selections,
previews, thumbnails and downloads consistently. Validate saved project/head
owners against the request scope, including on publish and reload. Never search
other owners to distinguish missing from unauthorized resources. Two owners
may use the same project ID independently; locks, leases and operation IDs must
not accidentally couple their projects.

Both `Project.owner_id` and the Blob completion head currently require
`local-dev`. Proposed contract changes are **project metadata version 4** and
**Blob head version 4**, with a shared validated owner type. Keep authored and
resolved **layout format 3** unchanged; decouple the current shared version
validation where necessary. Do not bump conversation/proposal records merely
because ownership is generalized. Check dependent readers, fixtures, examples
and version-error messages together during implementation.

The local development owner remains `local-dev`, explicitly supplied/defaulted
only by the local/CLI boundary. Fresh local projects use the updated metadata.
Existing projects and Blob heads remain untouched archives; clearly reject
unsupported versions, with no migration, legacy reader, backfill or silent
reinterpretation. Use fresh test roots/namespaces and document the new
project-versus-layout version distinction. This proposed break is part of
brief review, not permission to modify existing data.

## Explicit local and hosted execution

Use a small validated Local/Hosted mode contract, documented with the
implementation's exact setting names. The local launcher supplies Local
explicitly. Missing/unknown/contradictory API mode is a configuration error, not
an implicit authentication bypass. A deployed Azure worker must reject Local
mode using supported host/configuration checks, with critical mode/ingress
configuration independently read back in 020c.

Local retains loopback Host/Origin restrictions, credential-free Local storage,
explicit development Blob selection and existing opt-in live behavior. Do not
turn the local server into a network-accessible header impersonation endpoint.
Tests may inject identities at the trusted seam; do not ship a user picker,
fake-cookie login or publicly routable test-identity endpoint.

Hosted requires the configured HTTPS gateway origin, tenant/allowlist, private
Blob target/namespace and designated managed identity. No development target,
local authoritative storage, Azure CLI credential, key/SAS, secret fallback or
broad credential-chain fallback is allowed on that path. Service credentials
are separate from end-user identity. Expose a narrow credential selection seam
for storage/model calls and verify it with fakes; create identities, grant roles
and verify actual token acquisition in 020c.

Use the existing `gpt-5.4-mini` deployment at
`https://nkfoundry26.openai.azure.com/openai/v1/` for the intended hosted
application as well as local use. A second model deployment or Foundry resource
is not required. The provider change should be a narrow credential-selection
seam, not a model registry, routing layer or pluggable provider framework.
020c grants the application's managed identity appropriate access to the
existing service; 020d verifies actual model requests under that identity.

Keep model work explicitly disabled unless configured by the operator. This
brief grants zero live calls and does not reset historical allowances. Preserve
existing finite SDK timeouts, disabled transport retries, durable dispatch
claims, per-stage limits and uncertain-outcome handling. Hosted aggregate spend
controls/live-trial allowances remain a separate 020c/020d decision; do not
treat a local single-writer trial ledger as a cross-host budget.

## HTTP/browser integration

Keep one existing React/TypeScript/Vite application, not separate local and SWA
frontends. 020b implements the session states, API URL/credential behavior and
other code changes below, and verifies both local configuration and hosted
production-build configuration offline. 020c builds/publishes that application
to SWA and verifies Front Door routing, SPA navigation fallback, asset delivery
and Easy Auth end to end. No SWA deployment or infrastructure authoring is
hidden in 020b.

Propose a read-only `GET /api/session` endpoint returning minimal admitted
session metadata and an opaque stable identity key sufficient to separate UI
state between accounts. It uses the same identity/admission boundary as every
private route; do not return raw principal claims, credentials or allowlists.
Local returns an explicitly local development session. Errors use the
authentication/admission distinctions above. No custom auth cookie or token
store is introduced.

The generic shell is public. Before an admitted session is established, do not
load projects/private images or enable uploads/model work. Use ordinary
same-origin navigation to Easy Auth for sign-in/out and tightly bounded local
return paths; no caller-controlled external redirect. Show signed-out/expired
and access-restricted states separately, with sign-in or use-another-account
actions rather than redirect loops.

Hosted fetches use same-origin URLs and cookie credentials; original photos,
thumbnails, preview/modal images and downloads follow the same protected
origin without bearer tokens or SAS URLs. Explicit local development keeps its
current separate loopback API origin. A production build must not silently use
the current loopback default or an arbitrary cross-origin API. Update misleading
"Saved locally"/local-storage labels where relevant; no broader UI redesign.

For Hosted mutations require the exact configured HTTPS Origin, including for
multipart uploads; reject missing, `null` or foreign Origin before application
work. Apply to all supported unsafe methods, not just JSON requests. Keep
content-type/body limits and no permissive credentialed CORS. This is the
application CSRF defense alongside the trusted ingress, not a claim that CORS,
cookie attributes or a hidden button alone prevents CSRF. Platform auth/logout
endpoints remain Easy Auth's responsibility, verified separately in 020c.

Keep private responses, session metadata and errors no-store, and retain
nosniff for served images. Reads/status checks must remain side-effect-free.
No telemetry may log cookies, principal headers, tokens or private draft/photo
content as part of this integration.

### Access loss, logout and recovery

Centralize handling so authentication loss unmounts/clears all private views,
dialogs, selections, drafts, file inputs and object URLs, stops private polling,
and discards stale asynchronous responses. Handle 401/403 before generic
mutation-uncertainty UI obscures the need to sign in. A non-authentication 403,
such as rejected Origin, must not be mislabeled as session expiry.

Retain no private browser persistence or cross-account recovery state. After
reauthentication establish the new identity before any private view appears;
never flash the previous account's content. Authentication loss is detected
through session/private request responses; it does not promise clearing an
already rendered idle page at the exact server deadline. No background session
renewal or eight-hour client-side authentication timer is required.

After signing in, ordinary project/snapshot reads may restore saved content.
An interrupted operation requires manual **Check status** before further work;
do not automatically continue a prepared generation or replay a mutation.
Recover through existing owner-scoped saved state. Do not introduce a browser
recovery ledger; uncertain creation can be checked in the owner's project list.
Keep existing normal-operation observation behavior while authenticated.

Warn on explicit logout only for the agreed unfinished-work cases. Confirmation
must explain draft loss and that running server work may still complete. Natural
expiry cannot wait for confirmation. Aborting browser requests is not server
cancellation; preserve durable claims and uncertain outcomes. Further stages
after reauthentication still require explicit user action.

## Offline acceptance

Use existing pytest, fake Blob transport, scripted model and Vitest patterns;
all credentials/network are mocked or blocked. Extend focused existing test
files and add small identity/configuration tests where needed.

| Boundary | Required evidence |
|---|---|
| Identity/admission | Admitted A/B identities; absent/malformed/ambiguous/oversized principal; foreign tenant; unlisted identity including an administrator; invalid server configuration. Rejection precedes storage access/model dispatch. |
| Ownership | A/B create and reopen the same project ID with different photos/conversations; isolated listing, pending operations, selections, histories and assets. Attempts using foreign project/request/action/proposal/photo identifiers cannot read or mutate the other owner or reveal its existence. |
| Stored contracts | New project/head versions round-trip and reject mismatched owners/unsupported versions. Wrong-owner records cannot be published or accepted. Layout format remains 3; fresh Local CLI/web and fake Blob workflows preserve deterministic output and original bytes. |
| Mode/credentials | Missing/invalid mode and Hosted with local bypass/targets/credentials fail closed. Local works without Azure auth imports; Hosted selects only designated managed-identity credentials through fakes, with no live token calls or developer fallback. |
| HTTP protection | All routes, including session/images/downloads, enforce identity/admission. All mutations reject foreign/missing/null Origin without side effects. Preserve no-store, image headers, limits and ordinary not-found behavior. |
| UI/auth transitions | Public shell does not fetch private data; signed-in, signed-out/expired and denied states; empty/non-JSON 401/403; no redirect loops; same-origin credentials/images/downloads. Account changes and late responses cannot restore old content. |
| Draft/logout behavior | Expiry clears text/files/private views; logout prompts only for unfinished work; cancellation keeps the session; confirmed logout clears it. Saved work is not deleted and server cancellation is not claimed. |
| Manual recovery | Session loss during create/interpret/generate/select; same-owner saved-state/status recovery with no automatic POST. Different account sees no previous owner's content. Scripted dispatch counts and durable claims establish no duplicate model work. |

Run targeted API/storage/engine/agent tests covering changed ownership and
credential seams, affected UI tests, UI lint and production typecheck/build.
Before claiming implementation ready, run the full existing offline Python
and UI suites because ownership metadata crosses CLI, engine and persistence.
Do not install Python dependencies or alter environments implicitly; surface
missing tooling for the applicable approval.

Record implementation evidence and limitations in a separate `020b_results.md`
when work is actually performed, not as invented results in this draft. Update
implemented [architecture](../architecture.md), API/web guides, relevant CLI
examples/version documentation and existing lesson references as behavior lands.
No application-code tests are needed merely to review this specification.

## User-led local smoke check after automation

The local Vite UI and Functions API must remain usable with the documented
launcher arguments. Local development does not require Microsoft application
sign-in; the launcher explicitly selects the local development identity.
Preserve the opt-in development Blob and `-Live` paths, tested with fakes during
020b, without authorizing live use merely by retaining those capabilities.

After automated verification, provide the user with exact startup commands
and the local URL, using the existing environments, explicit Local storage,
no `-Live` and a fresh absolute data root. No console scripts or Azure setup
should be needed. The short check is:

1. Start the API and Vite UI; create a fresh project with 2-6 photos and confirm
   the project opens and original photos display without a sign-in prompt.
2. Return to Projects, reopen it and refresh the browser; confirm the saved
   project/photos remain available and model work is clearly disabled.
3. Restart the API against the same fresh root and reopen the project again.
   Report whether the local flow still feels intact.

This is a user-run check after automation, not an unattended trial. Record the
user's result before closing 020b; automated success is not a substitute.
It checks local integration, not real model behavior or hosted auth. A user-led
live conversation smoke check may be added with separate explicit bounded
authorization; it is not required by this model-free check and grants no
Copilot-initiated Blob/Foundry calls. Existing projects/archives are not test
fixtures to migrate or modify.

## Handoff and completion

020b is ready for user acceptance when the approved application integration and
offline evidence above are complete, documented and reviewed, and the short
user-led local smoke check has succeeded, with no claims of live
identity/session/isolation verification. User acceptance closes 020b;
automated success alone does not.

020c takes the implemented configuration contract and packages, chooses exact
resource names/settings in `ai-collage-prod`, and authors thin Bicep/publishing/
directory setup tooling using 020a as reference. It must verify permanent
registration/assignment/consent, trusted gateway ingress, managed-identity
permissions, SPA/error routing, eight-hour fixed-session configuration and
bounded expiry/refresh/removal behavior, followed by main/guest model-free
application isolation. Any shortened expiry test must be explicitly scoped,
restored and read back; it does not itself prove the full eight-hour wall clock.

020d separately authorizes bounded real model calls and the actual hosted
collage/pilot journey. No asynchronous job system, sharing, migrations, backup
framework, performance project, clean redeployment or proof-housekeeping work
is hidden inside 020b.
