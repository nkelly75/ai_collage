# Hosted UI cleanup before 020e

## Status and scope

Approved by the user after 020d closeout. Implemented and verified offline on
2026-12-02, then published to production SWA. The user subsequently responded
**"Looks great"**, accepting the deployed cleanup before requesting a documentation
deduplication. Complete and closed; this did not reopen 020d or authorize 020e
performance work.

## Changes

- Removed the explanatory storage/backend/original-photo banner everywhere.
  Hosted Sign out shares the existing branding/navigation header, retaining
  unfinished-work confirmation and account-change resets.
- Removed the separate hosted Sign out row above the full-height workspace.
  Diagnostics no longer add a document row. These were outside the desktop
  viewport budget; the transcript retains its own scroll and the preview can
  shrink without hiding the composer or photo labels.
- Diagnostic controls are URL-opt-in and use an accessible overlay, without
  changing collection or privacy behavior. Usage and lifecycle details live in
  the [web diagnostics guide](../web/README.md#built-in-load-diagnostics).

## Offline evidence

All 109 frontend tests across six files passed, as did existing lint/typecheck
and the Hosted production build. Focused additions cover hosted header/logout,
banner removal, exact URL opt-in, navigation retention, dialog dismissal and
unchanged user-triggered export. No new dependencies were installed.

An isolated local headless Edge instance served the production Hosted bundle
against synthetic GET-only fixtures, not Azure or real project data. Ten
proposal thumbnails, long transcripts, portrait/landscape previews and four/six
photos were exercised:

| Scenario | Document height / viewport height | Outcome |
|---|---|---|
| 1440 x 900, portrait/four photos | 900 / 900 | Controls and captions in vertical bounds; transcript scrolls internally. |
| 1280 x 720, landscape/six photos | 720 / 720 | Same; photo strip scrolls horizontally. |
| 1280 x 720, 125% root font | 720 / 720 | Same, with portrait/six photos. |
| 1024 x 576, effective 125% desktop viewport | 576 / 576 | Same, with landscape/six photos. |
| 390 x 844, stacked mobile layout | 1486 / 844 | Ordinary page scroll reaches photo captions. |
| 1280 x 420, very short desktop | 583 / 420 | Ordinary page scroll reaches photo captions. |

Send/help, Download PNG and photo-caption vertical bounds were measured, not
inferred from jsdom. The diagnostics dialog preserves document height, receives
focus, closes with Escape and restores focus to its opener. The mobile opener
does not overlap header links or Sign out. Browser evidence is in the session
artifacts `ui-cleanup-browser-results.json`, `ui-cleanup-desktop.png` and
`ui-cleanup-diagnostics.png`; the session-only harness uses existing Edge and
Node tooling. This is mocked offline evidence, not hosted-user sign-off,
physical-phone testing or a performance result.

## Publication boundary

Published the reviewed Hosted package
`build-c830f9a60f884669899476613fc0fb21` with the existing publisher's `-Target Web`.
The required production configuration readback passed, including live mode,
identity/storage/ingress bindings, 480-minute sessions and HTTP concurrency 16
with maximum one instance, 2048 MiB and no always-ready instances.
Existing static ingress/CSP/no-store configuration was retained.

Exactly three unauthenticated static GETs through the configured production
gateway returned HTTP 200 with `Cache-Control: no-store`; SHA-256 hashes of the
index, `index-DnoF-24u.js` and `index-DdDUABgz.css` matched the reviewed package.
Publication and static identity evidence are in session artifacts
`ui-cleanup-publish.txt` and `ui-cleanup-static-verification.json`.
No automated sign-in or application/model request was made to production.

The original handoff requested a saved-project refresh to inspect the header,
controls/captions and scrolling. The user's subsequent positive feedback records
hosted visual acceptance, rather than inferring it from offline/static checks.
No separate manual pass of every diagnostic control was reported; that is not
claimed as completed.

Zero model calls or Functions publications; no auth/consent/session/capacity
changes, storage/data mutations, SAS, load campaign or Git writes were made.
Existing hosted image-delivery limitations remain unchanged.
