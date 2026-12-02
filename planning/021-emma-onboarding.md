# 021: Emma's onboarding and a small invited pilot

**Status:** Guide/PDF refreshed and the separately approved mobile UI update
published and user-accepted on 2026-12-02. Reusable guest-admission tooling
remains a draft for review. Invitation, guest cloud preview/apply, model calls
and further deployments remain separately gated.
See [results](021_results.md) for preparation evidence and remaining gates.
020 remains complete and closed.

## Goal and scope

Help Emma try the existing hosted application without creating another
implementation/testing campaign. Reuse the same owner-operated admission
workflow if a small number of explicitly invited friends want to try it later;
this is not public registration or permission for users to invite others.

Deliver:

- One friendly [Markdown guide](../docs/getting-started.md), exported to a
  short PDF using the existing local browser. Iterate with the user before
  sending it. No help-page UI or application publication is required.
- A [single-guest helper](../infra/application/onboard-guest.ps1) taking an
  existing tenant guest object ID, with offline planning, explicitly opted-in
  cloud preview, confirmation before apply and readback.
- Two separately approved narrow-screen usability adjustments: chat-to-page
  scroll handoff and a **View current collage** shortcut. UI-only publication
  and the user's phone acceptance are complete.
- Later, separately approved invitation/admission and lightweight user-led
  feedback. Optional operator inspection only if a reported issue justifies it.

No other new product features, capacity tuning, storage migration, broad role grants,
consent changes or autonomous model/browser/load-testing campaign.

## Onboarding sequence and gates

1. User confirms the address Emma uses for her personal Microsoft account;
   Gmail is valid if it is that account's sign-in address. No credentials,
   recovery information or sign-in codes are requested.
2. With explicit authorization, send the tenant invitation by email. Record the
   guest object ID in this tenant, not a home-account ID or an email-derived ID.
   Emma accepts with her own account and tells the user when done.
3. Review the helper's read-only preview for that ID, then separately authorize
   applying the one-user access change. Preserve the main account and existing
   guests. Verify enterprise-app assignment, Easy Auth and backend admission,
   then retain the guest ID in the ordinary configuration.
4. Send the reviewed PDF and gateway link. Emma signs in, creates a small
   project, tries a layout and refinement, and downloads a PNG. Collect normal
   feedback; do not turn this into a timed or automated acceptance campaign.
5. Record the actual outcome and user closeout. Unexpected issues are reported,
   not implicit authorization for more changes or service calls.

The app's existing organizational identity consent covers `openid profile
email`; invitation, consent and admission are separate concepts. The guide
prepares Emma for a possible first-app-sign-in **Permissions requested** screen
showing `clg-nk75-prod-signin`, without promising that it must appear. A normal
non-admin guest should not be asked to consent for the whole organization.
Unexpected scopes or administrator-approval requests are stops for inspection,
not reasons to broaden permissions.

## Tooling boundaries

See the [operator instructions](../infra/application/README.md#adding-one-existing-guest-021).
No manual config edit is needed before preview: the helper computes the proposed
one-user addition in memory. It deliberately avoids the broader directory
reconciliation/bootstrap command.

After explicit apply confirmation it changes only the missing default app
assignment and the two approved-identity lists, preserving unrelated settings.
Readback precedes an atomic local configuration save; existing config edits
are not overwritten if detected. Settings changes may recycle the worker.
No Functions/SWA republish, eight-hour session change or new role is needed.

The three cloud changes and local save are not a transaction. Failures stop
with an explicit partial-access warning; there is no automatic retry,
revocation or rollback. An operator must inspect before explicitly rerunning.
A completed rerun should be a no-op; an interrupted run can finish the same
one-user addition without duplicating assignment or dropping other users.

Current service budget is **zero**: all prepared checks use fake Azure/Graph
responses or local files. Future cloud reads/writes and user-led paid model
use need their own explicit scope/approval. No Git writes or dependency
installations are included.

## Optional support, not a prerequisite

If Emma encounters a problem, consider the previously discussed
[read-only operator inspection](020-authentication-and-deployment.md#deferred-operator-data-inspection).
Any operator role, helper or live inspection requires separate identity/data
scope approval. Do not copy prompts, photos, bearer image links or credentials
into the public guide or routine logs.

Close 021 after the agreed access/guide handoff, user-led feedback and explicit
user acceptance. Deferred ideas stay in [LongFinger](LongFinger.md), not hidden
acceptance conditions for this phase.
