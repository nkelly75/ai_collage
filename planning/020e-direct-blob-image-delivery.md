# 020e: Direct Blob image delivery

**Status: Complete and closed with user acceptance on 2026-12-02.**
On 2026-12-02 the user activated `nkelly/web-perf` and explicitly authorized
implementation of this specification and Functions/SWA publication after
successful offline checks, including the scoped delivery policy changes.
Keep this a small, focused change without an automated browser or benchmark
campaign. See [execution results](020e_results.md) for progress and evidence.
The [closeout](020e_results.md#closeout-2026-12-02) records successful user-led
workflow, guest-browser and idle-renewal observations. This specification is
now a closed record, not authorization for further execution.
Agent inference allowance remains **zero**.

020c/020d remain closed with their recorded outcomes. This phase addresses
image-delivery reliability first and speed second; it is not another hosting
capacity investigation, model evaluation or general performance refactor.

## Agreed outcome

The backend authorizes image access; the browser reads image bytes directly
from the existing private production Blob account. Include original project
photos, proposal thumbnails, current/historical full previews and PNG downloads.
Uploads, project/conversation metadata, selections and model operations stay on
the existing authenticated Functions API.

One metadata response can supply multiple signed image URLs. Do not make a
Functions authorization request or storage delegation-key request for each
individual image. Initial project and conversation reads need not be combined
into one new page-bootstrap API just to achieve a literal single request.
New proposal URLs should arrive through the normal saved-conversation refresh.

Success means a more reliable, smoother image workflow, supported by focused
offline checks and explicit main/guest user acceptance.
Do not promise that direct delivery eliminates every 503 or speeds generation.

## Authorization and URL lifetime

- Use **user-delegation SAS**, signed using the existing workload managed
  identity, not storage account keys or the end user's credentials. The signing
  key stays server-side; the SAS token is part of each URL returned to the UI.
- Issue HTTPS-only, blob-specific, **read-only** grants for committed image
  objects that the authenticated owner is entitled to view. No container-wide,
  owner-prefix, list, write or delete grant; no generic sign-an-arbitrary-path API.
- Maximum validity is **ten minutes from successful authorization**. Renewal
  repeats normal admission, identity and project-ownership checks. Do not extend
  an old grant locally or use possession of an old URL to authorize renewal.
- The user explicitly accepts that a copied URL can work until expiry after
  logout, admission removal or application-session expiry. A URL issued just
  before session expiry can therefore outlive that session by up to ten minutes.
  Do not add custom session tracking to cap it to the remaining cookie lifetime.
- These are bearer URLs, not URLs bound to a browser, account cookie or CORS
  origin. Copying an unexpired URL conveys its limited read access; changing
  accounts does not revoke that copy. Expiry cannot retract downloaded bytes.
- Clear the UI's private views, pending work and in-memory asset URLs on the
  existing access-loss/account-change/logout paths, rejecting late responses.
  Never persist SAS URLs or signing keys in project records, browser storage,
  logs, diagnostic exports, screenshots containing credentials or test artifacts.

Use the standard Azure SDK signing facilities. Microsoft recommends user
delegation rather than account-key SAS when SAS access is needed; see
[Create a user delegation SAS](https://learn.microsoft.com/en-us/rest/api/storageservices/create-user-delegation-sas).
The chosen duration and bearer-access trade-off are this application's decisions.

## Delivery design

### Backend

Resolve logical photo/proposal identifiers through the existing owner-scoped
storage and published head. Issue URLs only for the exact immutable photo,
preview and thumbnail references reachable from committed application state,
not orphaned/unpublished candidates or guessed blob paths. Do not download,
decode, render or HEAD every image just to sign URLs. Keep metadata/reference
validation and existing publication integrity safeguards.

Advertise asset descriptors in the existing project and conversation responses.
Each descriptor identifies the logical asset, its immutable content identity,
the delivery URL and absolute expiry. Stable logical/content identities must
not depend on the changing SAS query. Update strict API/UI parsing together;
do not persist descriptors or bump layout/storage formats for transient access.

Provide one authenticated project-scoped batch renewal GET, provisionally
`/api/projects/{project_id}/assets`, covering the project's currently published
image references. Reuse the same descriptor construction for initial responses
and renewal; do not duplicate ownership/resolution logic. Renewal makes no
application mutation or model call.

Keep a bounded, expiry-aware delegation-key cache in backend process memory,
scoped to the configured storage account and workload identity. Obtain another
key when the cached key cannot cover a new grant's lifetime. Concurrent requests
must not cause an unbounded acquisition burst. Never cache an authorization
decision, private project head or user-visible URL across owners. Keep Azure SDK
network retries disabled as today; key-acquisition failure is explicit.

Metadata responses containing URLs remain `no-store`. Preserve the existing
no-store image policy through appropriate signed response overrides or verified
Blob headers; persistent browser caching is not an implicit second optimization.
PNG download must return the same stored bytes and existing useful filename,
without rerendering, opening a token-bearing tab or proxying bytes through
Functions. A browser-side CORS fetch followed by a temporary download object URL
fits the current download behavior.

Local mode keeps the existing loopback image/download workflow. Hosted mode uses
direct delivery, with no automatic proxy fallback or legacy Hosted delivery
compatibility implementation masking direct-delivery failures.

### UI and renewal

Retain URLs in page memory and reuse them while valid. Ordinary conversation
refreshes must not needlessly reset unchanged images or restart downloads just
because another signature was issued for the same immutable object.

When an asset is needed near/after its known expiry, obtain a fresh batch before
requesting it. Use a small expiry safety margin, shared in-flight renewal per
project/session, and cancellation/epoch protection for navigation and account
changes. Do not reload already displayed images solely because time passed.
An idle tab needs no perpetual renewal timer.

For example, after two idle hours with the eight-hour application session still
valid, displayed images stay in place and the user can request another layout
normally. Generation uses backend storage access, not the browser's expired
SAS URLs. The new proposal arrives with fresh image URLs; opening an old image
or downloading a PNG renews access when needed. No catch-up batch of image
downloads, page reload or sign-in is required.

Allow at most one renewal and one replacement asset attempt per failing load
cycle. Do not retry every image error, loop on missing/CORS/network failures or
turn storage failures into repeated session checks. Native image events cannot
reliably identify an HTTP 403; use known expiry and bounded handling rather than
pretending every image error is token expiry. After exhaustion show the existing
explicit unavailable/manual-recovery UI. No automatic inference, upload,
selection or mutation replay is introduced.

If renewal receives application 401/403 admission loss, use the existing
private-state clearing/sign-in flow. A Blob 403 alone must not sign the user out:
it can mean an expired SAS or a storage/configuration problem.

### Infrastructure and diagnostics

Use the existing application deployment tooling and exact production target.
The workload identity already has container-scoped data access; add only the
account-scoped permission required to obtain user delegation keys, normally
**Storage Blob Delegator**. Do not broaden data access to the whole account or
enable Shared Key/public anonymous access.

Configure Blob CORS for the exact production UI origin and required read
methods/headers. Add only the configured Blob account origin to the UI's
`img-src` and download `connect-src` CSP directives. Keep anonymous cross-origin
image requests and credential-omitting Blob fetches; application cookies and
identity headers must not be sent to Blob. CORS is not an authorization boundary.
Avoid wildcard origins/hosts and unnecessary referrer disclosure.

Retain the existing diagnostics controls and privacy protections; usage stays in
the [web diagnostics guide](../web/README.md#built-in-load-diagnostics).
Recognize direct assets using in-memory descriptor associations, recording only
safe asset categories, timings, outcomes and available correlation IDs. Do not
export raw Blob paths, owners, project identifiers or SAS query strings.
Explicitly test SDK/error logging and failed downloads for credential leakage.
Cross-origin detailed resource timings may be unavailable: CORS does not itself
grant Timing-Allow-Origin access, and zero/absent fields are not proof of cache
reuse or successful transfer. Do not add a telemetry service for this work.

## Focused verification and delivery

### Implementation and offline checks

The reviewed specification is approved. Implement the API,
storage-adapter, UI, Bicep/readback and directly related documentation changes.
Keep Azure SDK details at the existing adapter boundary; do not make the engine
or model provider aware of SAS. Use the user's active `nkelly/web-perf` branch;
do not commit, stash or discard existing work to prepare it.

Extend existing unit/contract tests for changed behavior rather than creating
a separate test framework or exhaustive browser matrix. Focus on:

- Batch URL issuance without image-body reads, per-image key acquisition or
  rendering; only published, owner-authorized image references can be signed.
- Read-only/HTTPS/blob scope and expiry, including delegation-key refresh/failure,
  clock boundaries, absent assets and no account-key/credential fallback.
- Identity isolation, guessed/foreign asset rejection and private-state clearing.
  A copied valid SAS working until expiry is expected, not a failed isolation
  test; unauthorized issuance or signature/path tampering succeeding is a defect.
- Deterministic expiry/renewal tests, single-flight requests, bounded attempts,
  stable images across metadata refresh, navigation/access-loss races, and
  distinguishable application-session versus Blob failures.
- Direct thumbnail/full-preview/photo/download behavior, byte-identical PNG
  downloads, filenames, unavailable/manual recovery and unchanged Local mode.
- Credential-safe API/browser/SDK failures and diagnostic exports; narrow
  CORS/CSP/RBAC declarations and readback. Use offline Azure fakes, not live SAS.

Run the smallest existing affected suites, frontend lint/typecheck/build and
relevant infrastructure checks. No new automated browser harness, responsive
viewport campaign or scripted performance comparison is required. Leave visual
and end-to-end hosted acceptance to the user.
Update `architecture.md` and current usage/operator docs for implemented behavior,
not as evidence of deployment. A small dependency change is allowed only if
separately permitted by repository rules; no new tooling installation is assumed.
If implementation reveals a materially larger change, surface that rather than
expanding this phase into a general refactor or validation project.

### Deployment and user-led acceptance

The user's conditional deployment approval covers this sequence after successful
offline checks:

1. Apply only the reviewed delegation permission, Blob CORS and exact-origin CSP,
   publish the affected API/UI packages, and read back protected configuration.
   Use existing tools; no fresh environment, resource-group deletion or broad
   infrastructure redeployment simply to publish application changes.
2. The user exercises existing main/guest projects: photos, history, current and
   historical previews, reopen, PNG download and new proposal delivery.
3. The user checks continuing after URL expiry with a valid application session.
   The two-hour return example above is the expected behavior, not a mandatory
   two-hour automated wait. Keep production's eight-hour session policy unchanged.
4. Record the user's observations and any actual failures. Existing diagnostics
   can support investigation if needed; no fixed baseline/candidate run count,
   automated sign-in or separate measurement campaign is required.

Do not export cookies, inspect other users' data or infer browser access from
resource ownership. No agent model calls, load/concurrency campaign, broad retry
loop or new service/request-budget framework.

All in-scope images and PNG downloads must use direct Blob reads, with the
authorization/expiry/privacy checks passing. The user judges practical
reliability, loading and renewal behavior and closes the phase. Do not claim a
measured speedup without measurements; offline success or deployment readback
is not user sign-off.

Agree the narrow rollback before cloud changes: restore the preceding reviewed
API/UI packages and corresponding policy/role changes if required, without
changing data or disabling models automatically. Do not ship a permanent
dual-path delivery flag to make rollback possible.

## Preserved boundaries and exclusions

Preserve original photos, immutable stored packages and archived data; model
behavior, dispatch/recovery guarantees, paid-call limits and enabled live mode;
main/guest admission and consent; fixed eight-hour sessions/zero refresh grace;
HTTP concurrency 16, maximum one instance, 2048 MiB and no always-ready instances.

No public container, SAS persistence, new storage layout/migration, image
regeneration, new photo thumbnails, CDN image cache, proxy fallback, upload SAS,
new user onboarding, custom session manager, generic client/thread/process tuning,
Functions capacity change or clean-redeployment exercise. Proof-environment
retirement is separate work. Do not add a `LESSONS.md` entry unless the implemented
approach works well and the user agrees the concrete lesson.

No staging, commits, pushes or branch changes are authorized by this approval.
Stop on unexpected permission expansion, credential disclosure, owner-isolation
failure, uncertain cloud mutation or a required change outside these boundaries.
