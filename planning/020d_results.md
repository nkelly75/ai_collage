# 020d results: Hosted model enablement

**Status: Complete and closed with explicit user acceptance on 2026-12-02.**
The user explicitly approved [the brief](020d-hosted-model-enablement.md) for
execution and subsequently confirmed the hosted workflows and 020d closeout.
Parent 020 and broader pilot work are not closed by this acceptance.

## Persistent configuration and offline verification

The required boolean `liveModelsEnabled` in `infra\application\prod.json` is
now `true`. Strict validation rejects missing/non-boolean values. Bicep maps it
to `AI_COLLAGE_LIVE="1"`/`"0"`; deployment/target messages, configuration
readback and the admission-update guard use the same desired state. The latter
preserves either configured mode when separately authorized; no guest-removal
experiment was performed.

Focused fake-Azure tests cover both states, invalid/missing values, opposite
valid-state rejection without writes, unrelated-setting preservation and the
compiled Bicep expression. The selected run had 48 passes and one failure in
the new test's compiled-resource selector, not the template; after correcting
that selector, all five focused compilation/mismatch cases passed. Together
these cover all 49 selected cases; 18 unrelated cases were deselected.
Compilation used the existing local Bicep compiler with `--no-restore`.
Changed PowerShell entry points and the session-only rollout helper parsed
successfully. No dependencies or application packages changed.

The [operator guide](../infra/application/README.md#model-enablement-and-disabling-again)
documents setting-only enable/disable, protected-configuration checks and
uncertain-write handling. Disabling uses persistent `false` plus matching
`AI_COLLAGE_LIVE=0` update/readback; it does not cancel already dispatched work.

## Setting-only rollout, 2026-12-01

Confirmed the recorded subscription/tenant and exact Function App
`clg-nk75-prod-api` in `ai-collage-prod`. Full readback first passed with the
existing disabled state, using a temporary verification-only config copy
that was removed afterward. Permanent desired-state validation was not weakened.

At **16:32:41 UTC**, issued one supported app-setting update containing only
`AI_COLLAGE_LIVE=1`. Read back live `"1"` and matching before/after fingerprints
for all five protected groups:

| Protected configuration | Outcome |
|---|---|
| Functions runtime, package-deployment configuration and capacity | Unchanged |
| Attached managed identities | Unchanged |
| Web/ingress configuration | Unchanged |
| Authentication/session configuration | Unchanged |
| Every application setting except `AI_COLLAGE_LIVE` | Unchanged |

Full normal configuration readback passed at **16:33:39 UTC**, including
Python 3.12, HTTP concurrency **16**, maximum **one instance**, **2048 MiB**,
**no always-ready instances**, fixed **480-minute sessions/zero refresh grace**,
main/guest admission, private keyless storage, existing scoped identity roles,
secretless trust, ingress and monitoring bindings.

Non-secret evidence is retained in the session artifact
`files\020d-model-enablement-20261201T163138.json`; outcome:
`configuration-readback-passed-no-inference-or-application-probes`.
Its hashes cover protected values without storing those values or credentials.

**Live mode was left enabled.** No full resource deployment, package publication,
HTTP application probe, inference/preflight/replay, role/user change, capacity
change or retry occurred. No Git staging/commit/push/branch change was made.
Original photos and archived data were untouched. Existing runtime/model limits,
no-automatic-network-retry behavior and diagnostics remain unchanged.

## Original user handoff and acceptance criteria

The configuration rollout alone established no hosted inference outcome.
The handoff assigned all model-driven browser testing to the user:

- Main account: initial collage, conversational refinement, history, PNG
  download and reopen of the saved project.
- Existing guest: the same workflow with separate data.
- Explicit user sign-off before closing 020d.

Report actual failures rather than replaying inference automatically. The 020c
image delays/503s remain accepted limitations, not resolved by this enablement.
Emma/pilot onboarding, direct-storage SAS delivery, performance/retry changes
and previously uncompleted session/access experiments remain outside this work.

## Initial user-led results, 2026-12-01

The user reported that the hosted workflow went well: several edits, more than
one current-collage change, and a good-looking final P010 in `project-1`.
This is positive user feedback, not inferred guest/download/reopen acceptance
or explicit closure of the complete phase.

Authorized read-only telemetry inspection found 71 application request
completions, all HTTP 200/201, during activity from approximately
17:38 to 17:49 UTC. These include ten generation requests, eleven conversation
request submissions and two current-collage selection changes. All 71 matching
gateway records were also 200/201; no application error events or AppExceptions
were returned for the inspected post-enablement window through 17:51 UTC.
Generation handler duration was about 6.2 seconds median/13.4 seconds maximum;
conversation-request handler duration was about 5.4 seconds median/25.8 seconds
maximum. These are server measurements, not browser end-to-end timings or
per-model-call accounting.

Logs deliberately omit project/user IDs, so these are testing-window
observations, not independently project-attributed records. Direct inspection
of the saved `project-1` head was denied because the operator lacks Blob data
read permission. No role changes, storage keys, application probes or model
calls were used to work around that boundary; P010's persisted contents were
not independently verified.

Non-secret query results remain in session artifacts
`files\020d-user-test-{events,requests,gateway,exceptions}-20261201.json`.
No deployment or application data was changed by that inspection. Live mode
remained enabled; user acceptance was outstanding at this point.

## Main-account project reload with history images, 2026-12-01

The user returned to the regular account in Edge and reloaded the earlier
`project-1`, reporting that all images loaded quickly: **ten proposal
thumbnails, four project photos and the P010 preview** (15 image assets).
No image failure was reported for this reload. This is positive user-led
evidence of saved-project/history display under the current HTTP concurrency
16/one-instance configuration.

The user noted that this might be just below the configured limit. However,
15 displayed image assets is not a measurement of simultaneous Functions
requests: browser scheduling/caching and overlapping metadata requests were
not measured. No precise timings or new diagnostics/telemetry were collected.
Record this as an encouraging normal-use observation, not proof of an exact
concurrency threshold, overflow behavior or resolution of the accepted 020c
image-delivery limitations. It does not by itself close 020d.

## Guest sign-in: consent prerequisite

The user's Brave guest sign-in reached Microsoft's **Need admin approval**
screen for `clg-nk75-prod-signin`. Read-only Graph inspection confirmed the
correct production registration, assignment-required policy and exactly two
assignments including the approved guest. The app declares no downstream API
permissions. At that inspection, only the main account had principal-specific
`openid profile email` consent; no guest consent grant was present.

This matches the earlier 020a proof's consent prerequisite, but that proof used
a different application: its grant does not transfer to production. Guest
workflow acceptance was initially blocked before application entry. A narrow
guest-specific remedy was proposed, but not applied; the user instead requested
the organizational approach recorded below. Initial read-only evidence:
`files\020d-guest-consent-readback-20261201.json`.

## Authorized organizational identity consent, 2026-12-01

The user explicitly instructed: "Please apply the organizational consent and
document what you did." This supersedes the earlier guest-specific proposal;
it is a separate authorization following the original model-enablement rollout.

Created **one** `oauth2PermissionGrant` for `clg-nk75-prod-signin`'s existing
enterprise application and Microsoft's identity/Graph resource, with:

- `consentType: AllPrincipals`, `principalId: null`;
- exactly `openid profile email`, with no downstream data/API scopes;
- no tenant user-consent policy change, new user invitation, application
  assignment, role elevation, registration change or access-list change.

Before the write, full production configuration readback passed. Direct grant
and inventory readback completed at **18:09:13 UTC**. The pre-existing main
account's personal consent remained unchanged. All eight protected fingerprint
groups matched before/after: runtime/deployment/capacity, identities, web
configuration, authentication, every app setting, registration, enterprise
application and assignments. Live models remain enabled; no model calls,
browser probes, package publication, redeployment or automatic retries occurred.

**The existing guest already had admission at all three layers**, verified
before and after: enterprise-app assignment, Easy Auth identity allowlist and
backend approved-user list. `appRoleAssignmentRequired` remains true.
Organizational consent does not admit additional users.

The explicit `directory.ps1 -GrantIdentityConsent` operation now provisions/
verifies this organizational identity-only state rather than personal grants
per user. It preserves existing personal grants, tolerates ordinary scope
whitespace, avoids duplicate matching consent writes and rejects unexpected
scopes/resources/principals or readback mismatch. Thirteen focused offline
consent/admission tests passed; PowerShell parsing and whitespace checks passed.
The live operation did **not** run full directory reconciliation: it created
only the specific Graph consent grant.

Evidence: `files\020d-organizational-consent-20261201T180726.json`, outcome
`organizational-identity-consent-verified-admission-unchanged`. The
[operator guide](../infra/application/README.md#sign-in-consent-versus-user-admission)
documents the distinction and future onboarding. Emma will still require
authorized invitation/assignment and approved-user configuration, but should
not require another consent grant for these same scopes on this application.

At this point the guest's successful browser retry and collage workflow were
still unconfirmed. No Git staging, commit, push or branch change was made;
original photos and application/archive data were untouched.

## 020d closeout: user-accepted hosted workflows, 2026-12-02

After the consent change, the user confirmed successful guest sign-in and
creation of `guest-1`. The main-account `project-1` generation, refinements,
history selections and reload of P010 were already reported above. The user
subsequently confirmed that PNG download and the guest's generation,
refinement, history and reopen work, and explicitly stated:
**"I'm confirming 020d is complete."**

This closes 020d with user acceptance of the main/guest hosted workflow.
These are user-led observations, not agent inference trials. No additional
cross-account negative-access test was separately reported; do not turn
acceptance into evidence of an unperformed test.

Live mode remains enabled with the recorded 16/one-instance configuration,
existing admission restrictions and organizational identity-only consent.
No new cloud operations or model calls were performed for this documentation
closeout. Preserve current diagnostics; closure does not authorize removal.
Accepted 020c image-delivery limitations remain limitations despite the
successful 15-image reload.

No 020d implementation or acceptance task remains open. Emma/pilot onboarding,
operator read-only Blob inspection, SAS/performance work and parent-020
closeout remain separately scoped follow-ups, not unfinished 020d work.

## Natural session expiry and sign-in: user observation, 2026-12-02

The user reported that the session had expired naturally by the morning and
that signing in again was easy, explicitly accepting session handling as
**good enough for now**. This adds positive normal-use expiry/reauthentication
evidence after 020d closeout; no additional session experiment is required by
this acceptance.

The exact expiry interval was not measured. This does not claim a timed proof
of the configured eight-hour boundary, session revocation after guest removal
or completion of the previously unperformed shortened-session/access tests.
No configuration change, cloud operation or model call was made.
