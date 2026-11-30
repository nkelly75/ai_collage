# Authentication and deployment design

**Status:** Initial design direction recorded on 2026-11-29. This document
describes proposed deployment behavior, not an implemented or verified service.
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
Real application authentication/ownership remains unimplemented or unverified.
Authoring approval alone is not approval to provision
resources, change Entra configuration or execute live tests.

This is the living design companion to [architecture.md](architecture.md),
which describes implemented behavior. It answers what we are designing and why,
not what work is approved or how a trial is executed. The
[020 parent tracker](planning/020-authentication-and-deployment.md) holds scope,
stages, test sequencing and approval gates; granular briefs define execution,
and future results records hold evidence and accounting.
The [planning index](planning/README.md) summarizes status.

## Goal and current baseline

Deploy the existing React/Vite UI and Python Functions backend as a private,
explicitly permitted-user collage application. Preserve original photos,
deterministic rendering, the existing agent/application boundaries and offline
CLI/replay workflows.

The local web/API and Local/Blob persistence are implemented; bounded
[019](planning/019-storage-abstraction-and-blob-persistence.md) is closed.
The API still uses a fixed development owner and developer credentials for
development Blob access. That is not end-user authentication or hosted readiness.

## Decisions and verification status

| Area | Direction | Verification status |
|---|---|---|
| Backend | Retain Python Azure Functions; trial Flex Consumption in East US with the smallest practical proof instance. | Local Functions are implemented; Flex is the proof candidate, not a verified deployed selection. |
| End-user identity | Personal Microsoft accounts through the existing workforce Entra tenant, with explicit application admission. | Selected direction; existing tenant/account configuration has not been inspected for this work. |
| Browser authentication | Prefer server-directed Easy Auth with a secure session cookie and one browser origin. | Selected approach to trial; proxy/cookie behavior is not yet proven. |
| Routing and static hosting | Trial manually configured Front Door Standard with SWA Standard and direct Functions routing. | Proposed arrangement; cost researched, no resources provisioned. |
| Domain | Use the gateway's generated HTTPS hostname; no custom domain initially. | Selected scope; callback configuration remains to be proven. |
| HTML/JavaScript | Public generic application shell; protect all private data and operations at the API. | Selected direction; sign-in UI and backend enforcement are unimplemented. |
| Ownership | Stable verified identity mapped to an owner namespace, with backend enforcement on every operation. | Existing storage partitioning is a foundation, not authenticated isolation. |
| Service access | Backend managed identity and least-privilege Blob/Foundry permissions. | Deployment work remains; do not forward users' Azure credentials. |
| Automation | Bicep for Azure resources; guarded PowerShell/CLI for Entra and publishing. | Isolated 020a package authored; offline validation does not establish cloud compatibility or production deployment. |
| Sessions and scaling | Platform-managed sessions; no custom session manager or Redis planned. | Verify the chosen hosting plan; correctness must survive restart/scale-out. |
| Admission removal | Block new sign-ins; existing authenticated sessions may continue until their original expiry, without indefinite refresh. | User-selected policy; expiry/refresh/removal behavior remains a proof gate. |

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
the same origin. Exact session lifetime, refresh and logout behavior require
proof; no custom browser token store or distributed session cache is planned.
Removing admission blocks new sign-ins, while an already authenticated session
may remain usable until its original expiry. This does not require immediate
cookie invalidation, but refresh must not extend removed users' access
indefinitely. Production lifetime and exact enforcement remain unproven.

OpenID consent is separate from admission/assignment. In the isolated proof,
the main account consented to `openid profile email`, and the user subsequently
approved those same identity scopes for the guest only. No tenant consent policy
or downstream Graph data scope was added; see [020a results](planning/020a_results.md).

## Automation and lifecycle

Bicep should describe Azure resources, managed identities, role assignments,
routing, Easy Auth settings and origin restrictions. Building/publishing UI and
Functions packages is a separate deployment step. Entra registrations, enterprise
application assignment and invitations require suitable directory permissions,
separate from Azure resource deployment permissions. Scripts/CLI are acceptable;
the Microsoft Graph Bicep extension is optional, not an automation prerequisite.

Prefer the documented [Easy Auth managed-identity client assertion](https://learn.microsoft.com/en-us/azure/app-service/configure-authentication-provider-aad#use-a-managed-identity-instead-of-a-secret)
for the workforce provider: a dedicated user-assigned identity trusted by the
Entra registration through federation. Direct secretless bootstrap on Flex
remains to be proven; do not silently substitute an implicit flow or client
secret. Flex host/deployment storage also supports managed identity.
No Key Vault is currently selected.

Runtime and publishing credentials are separate: the documented SWA CLI path
uses a publishing token. Retrieve/use it only during authorized publishing,
without source/log/output or persistent credential storage. Verify publishing
with Functions basic authentication disabled and application origins restricted.

Keep pilot resources disposable and separate from existing development resources
and archived project data. Teardown must explicitly preserve photos/projects and
identify any Entra configuration to retain or remove. Resource deployment alone
does not remove directory registrations or stop every other service's charges.

## Unresolved design questions

| Area | Decision still needed |
|---|---|
| Functions hosting | Verify the East US Flex candidate, runtime, smallest practical instance, scale settings and compatible request durations. |
| Trusted ingress and routing | Supported origin controls, forwarded-host handling, callback configuration and SPA/API routing behavior. |
| Identity and admission | Existing tenant/account configuration, exact admission enforcement and stable owner-key representation. |
| Browser sessions | Session lifetime/refresh/logout, denied-access behavior and CSRF controls across supported mutations. |
| Service credentials | Verify secretless Easy Auth bootstrap and host/deployment identities; safely handle the separate SWA publishing token. |
| Operations | Deployment dependencies, diagnostics and separation of disposable hosting from retained data/directory configuration. |

[020](planning/020-authentication-and-deployment.md) tracks how these questions
will be resolved through gated work. The
[draft 020a brief](planning/020a-hosting-and-authentication-proof.md) owns exact
fixtures, browser steps, request durations, proposed limits and execution gates.
The parent retains overall test sequencing and baseline pricing;
[020a results](planning/020a_results.md) holds authoring evidence and remaining
proof requirements. The approved authoring pass does not authorize deployment.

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
