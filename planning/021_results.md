# 021 results: Onboarding preparation

**Status:** Guide/PDF refreshed; mobile UI published and user-accepted on
2026-12-02. Guest-admission tooling remains a draft for review.
Emma's Microsoft sign-in address is awaiting confirmation.
See the [021 brief](021-emma-onboarding.md) for scope and approval gates.

## Offline deliverables

- [Friendly guide](../docs/getting-started.md): invitation/sign-in expectations,
  the gateway link, projects and photo numbers, layout-only AI, four example
  prompts, history/download and a short troubleshooting/privacy note.
- [PDF exporter](../docs/export-guide.ps1): PowerShell Markdown conversion and
  locally installed Edge, with no external page assets or package installation.
  PDF output is ignored under `docs\.artifacts`; Markdown is the editable source.
- [Reusable onboarding helper](../infra/application/onboard-guest.ps1):
  add one existing enabled non-admin guest, preserve all configured users and
  unrelated settings, preview before confirmation, read back changes and save
  the guest list only after successful live verification.

The helper is not an invitation sender, self-service sharing feature or
capacity increase. Directory registration, organizational consent, service
roles, original photos and archived data are unchanged.

## Offline preparation verification

- **43 targeted infrastructure checks passed**, including 13 new onboarding
  cases and directly related existing configuration/directory/session checks.
  Every Azure CLI/Graph operation used a fake; no real service was queried.
- New cases cover the offline default, read-only cloud preview and `-WhatIf`,
  invalid input, wrong tenant/member/disabled/admin identities, admission and
  session-policy drift, preservation of existing users/settings, idempotent
  reruns and explicit recovery after a partial failure.
- The checks caught a PowerShell member-access shorthand that obeyed `-WhatIf`
  and suppressed the preview's identity reads. Explicit property access fixes
  that path. The shared fake-cloud baseline now includes the already-deployed
  020e CORS/Delegator policy so existing admission readback checks reflect
  current production declarations; no production policy was changed.
- Both new PowerShell scripts parse. The generated PDF's text was inspected:
  **two pages**, with sign-in/project setup first and conversation/download/help
  second. Its embedded gateway hyperlink was verified.
- Local document references and patch whitespace were checked. No packages
  were installed, Python environments changed, cloud settings modified or
  application code published. `prod.json` and the user's staging are unchanged.

Successful offline checks are not evidence of Emma's invitation redemption,
deployed admission or user acceptance. The helper is prepared, not live-tested.

## Guide review and mobile usability

The first guide review requested plainer headings, no personal subtitle,
cloud-storage reassurance and a consistent administrator term. The revised
draft uses "Getting started", "Review and download" and "the app administrator",
and omits the copied-image-links warning. These wording choices remain open to
user revision. Following the author's successful phone trial, the Markdown
now supports laptop or phone use and reopening a saved project on either;
it explains that Current collage is below the conversation on a phone.
The user subsequently approved PDF regeneration; the current two-page PDF
now includes this device guidance.

The author reported successful phone use and continuing the same project on a
laptop, then returning to the phone. This is positive normal-use evidence, not
Emma's onboarding or a general mobile/browser compatibility claim. Nested
chat/page scrolling made the lower Current collage panel initially hard to
discover. The user subsequently approved two small mobile improvements:
vertical scroll handoff from chat to page and a **View current collage**
shortcut beside the Conversation heading. Both are implemented below 992px;
the shortcut scrolls to and focuses the preview without changing saved state
or the unsent message. Desktop retains its contained transcript scrolling
and does not show the shortcut.

Offline verification: all 52 workspace tests passed, including the shortcut's
focus/scroll and no-extra-request regression case; frontend lint and the
type-checked production build passed. A local Edge fixture using the built
stylesheet confirmed shortcut visibility, scroll containment and heading
wrapping on either side of the breakpoint (991px and 992px). This is not
physical-phone gesture acceptance. These checks preceded the separately
authorized publication recorded below.

## UI publication and PDF refresh (2026-12-02)

The user explicitly authorized UI deployment and PDF regeneration.
`publish.ps1 -Cloud -Target Web` published the reviewed Hosted build from
`infra\application\.artifacts\build-9c74f729a21b4a62913d24dafe31f251`.
Production configuration readback passed before publication. Functions,
runtime settings, guest admission and directory assignments were not changed.

Gateway verification returned the expected shell and anonymous boundaries
(200 root, 401 gateway session, 403 direct API/SWA origins, 404 missing asset).
The served HTML, `index-DMSpdKii.js` and `index-DuETz-8Y.css` matched the reviewed
package byte-for-byte by SHA-256. This verifies publication, not phone gestures
or authenticated main/guest acceptance.

`docs\export-guide.ps1` regenerated
`docs\.artifacts\Collage-studio-getting-started.pdf` from the current Markdown.
Its two-page structure, phone/cross-device wording and clickable gateway link
were verified. No dependencies were installed or Git writes performed.

After publication, the user confirmed: "The mobile tweaks worked perfectly."
This closes the bounded mobile-usability follow-up. It does not establish
Emma's onboarding, live guest-helper verification or general phone/browser
compatibility, and does not close 021.

## Remaining user gates

Review the tooling; confirm the account; separately authorize the invitation
and cloud preview/apply; then collect Emma's normal-use feedback and explicit
021 closeout.
Operator inspection is optional and separately scoped if needed.
