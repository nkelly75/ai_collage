# 020e execution results

**Status: Complete and closed with user acceptance on 2026-12-02.**

## Authorization and scope

On 2026-12-02 the user activated `nkelly/web-perf`, authorized the
[reviewed specification](020e-direct-blob-image-delivery.md), and permitted
Functions/SWA deployment after successful offline checks. No Git writes,
agent inference, automated sign-in/browser campaign or general tuning is authorized.

## Implemented behavior

Hosted metadata and the authenticated project asset batch endpoint issue
ten-minute, exact-blob read-only user-delegation SAS descriptors. Signing reuses
the workload managed identity, caches one account/identity delegation key and
resolves committed owner-scoped references without downloading image bodies.
The UI reads all in-scope images/downloads directly from Blob, shares on-demand
renewal, preserves displayed images during idle expiry, bounds replacement and
clears URL state on access loss. Local image routes remain unchanged.

The focused delivery template configures exact-origin read CORS and Storage Blob
Delegator only. Publisher/readback support the exact Blob origin and CSP.
No data/layout version, model, session/admission, capacity or original photo changes.

## Offline evidence

- API-environment storage/API suites: **349 passed**, with explicit Local mode
  and API/repository import roots; all network connections prohibited by fixtures.
- Frontend typecheck/lint and **114 unit/component tests passed**.
- Scoped/full Bicep compiled; Hosted build succeeded. Packaged Python sources
  matched the reviewed workspace and indexed all **13** routes with networking blocked.
- Added focused checks cover SDK SAS scope/expiry/key reuse and refresh, safe signing
  failures, committed/foreign reference resolution without image-body reads,
  authenticated batch delivery and disabled Hosted proxy routes.
- UI checks cover single-flight renewal, idle stability, bounded image replacement,
  late account-switch responses, credential-omitting PNG bytes and diagnostic privacy.

Earlier stale Hosted fixtures were updated for the intentional descriptor contract.
The first combined Python invocation omitted explicit Local mode for storage-owned
HTTP journey tests; the corrected offline invocation passed without auth changes.

## Rollback and deployment

Retain preceding reviewed Functions package
`build-ecb64e89608b485ba88e05d035763cf3` and SWA package
`build-c830f9a60f884669899476613fc0fb21`. Before mutation, capture actual Blob CORS,
workload role inventory and protected configuration; inspect focused what-if.
Rollback restores the preceding packages and captured policy/role state together,
not a permanent proxy flag, data migration, model disablement or broad redeployment.
Do not use the new publisher's Blob CSP when restoring the old SWA package:
restore that package's captured `staticwebapp.config.json` as well.

Applied only the existing data account's exact-origin Blob CORS and one
account-scoped Storage Blob Delegator assignment for the existing workload.
The reviewed what-if contained exactly those two changes. The first preview
would have omitted the existing disabled retention-policy defaults; the template
was adjusted to preserve them before any apply.

Azure returns an empty CORS request-header list as `[""]`; readback now recognizes
that encoding as no allowed custom headers. The policy deployment succeeded
once; it was not replayed after the initial readback representation mismatch.

Published candidate **`build-16880942aaf9460781f99bc2afbadcaf`**:

| Verification | Outcome |
|---|---|
| Functions | Remote Linux build/publication completed; ARM confirmed all 13 Functions and the new `project_assets` route. Core Tools subsequently exited 1 on its protected-origin 403 probe; Functions were not republished. |
| SWA | Published the same reviewed package separately with `-Target Web` after confirming Functions were already indexed. |
| Served static identity | Gateway index, `index-D_wCXX1R.js` and `index-DdDUABgz.css` SHA-256 matched the reviewed package. |
| Browser policy | Served CSP includes only the configured Blob account for direct image/download access. Exact-origin anonymous Blob GET preflight returned 200; no private image was accessed. |
| Anonymous boundaries | Gateway shell 200, gateway session with forged headers 401, direct Functions 403, direct SWA 403 and missing asset 404. |
| Protected configuration | Full readback passed: live models enabled, fixed 480-minute session/zero refresh grace, admission/identities/ingress, private keyless storage and exact role/CORS inventory. Capacity remains 16 HTTP requests, one instance, 2048 MiB and no always-ready instances. |

Session-only evidence: `020e-predeployment.json`, `020e-delivery-whatif.json`,
`020e-policy-apply.txt`, `020e-functions-publication.txt`,
`020e-indexed-functions.json`, `020e-web-publication.txt` and
`020e-static-verification.json`. They contain no issued user SAS URLs.
Zero agent inference calls, authenticated browser automation or private-image
cloud reads. No staging, commit, push or branch mutation.

## User-led acceptance

User observations on 2026-12-02:

- Existing `project-1` through P010: the supplied Network capture showed all
  visible original-photo, thumbnail and preview requests returning 200. The user
  also confirmed PNG downloads looked good.
- Three further conversation edits produced one new preview and thumbnail per
  generated proposal. All visible image requests succeeded. Repeated P012 modal
  viewing showed a preview request only on the first opening; this is consistent
  with retained/in-memory image reuse, not proof of persistent caching.
- After more than ten minutes idle without refreshing or interacting with the
  page, the user confirmed PNG download worked as expected: an `/assets` renewal
  followed by a single `preview.png` request, rather than a batch of image downloads.
- Local inspection of the supplied renewal JSON found 30 descriptors: four
  originals, 13 previews and 13 thumbnails. All used the configured HTTPS Blob
  origin, exact-blob read-only grants and signed `no-store`; descriptor expiries
  agreed with signed expiries. No URLs or signatures are reproduced here.
- The user subsequently confirmed that the guest-user experience in Brave
  worked equally well.

These observations support existing-project viewing, new-proposal image delivery,
PNG download and on-demand renewal after idle expiry for the reported run.
The observations now also include explicit positive guest-browser feedback in
Brave. No measured speedup or general reliability claim is established.

## Closeout, 2026-12-02

After confirming the guest experience, the user asked whether any further 020e
checks or 020 subphases remained and requested tracker updates if not.
The agreed bounded checks are satisfied by the offline evidence, deployment
verification and reported user-led viewing, conversation, download and idle
renewal behavior. No further test campaign is required for 020e acceptance.
020e is complete and closed; parent 020 is also closed in its
[tracker](020-authentication-and-deployment.md#parent-closeout-2026-12-02).

This does not turn earlier unperformed cross-account negative, exact session
boundary or revocation checks into passes, or establish that all image failures
are eliminated. Main/guest application behavior and practical renewal are
accepted within this learning project's scope.

The possible SAS/Front Door `LESSONS.md` entry remains discussion only; no entry
was added. Pilot onboarding, operator inspection, further tuning and additional
live experiments need separate scope/approval. No Git writes, cloud changes or
model calls were performed for this documentation closeout.
