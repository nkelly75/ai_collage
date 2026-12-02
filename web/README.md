# Collage studio: current collage, conversation and history

React + TypeScript + Vite, styled with Bootstrap/React-Bootstrap. Create, list
and reopen photo/canvas projects through the local Python API. Saved projects
have a real conversation and immutable, backend-rendered previews. The original
scripted prototype has been removed; `/demo` now shows the ordinary not-found
page, not a fake project or fallback for API errors.

## Run in PowerShell

Use Node **24.22.3** (pinned in `.nvmrc`, supported by nvm-windows) and its bundled
npm. From the repository root:

```powershell
Set-Location web
npm ci
npm run dev
```

`npm ci` downloads locked dependencies; skip it when already installed and the
lockfile is unchanged. No global frontend packages are needed.
Start the [local Python API](../api/README.md) in a separate terminal. Browsing
and creation need no model access. Live conversation requires the explicit
backend opt-in `.\api\start.ps1 -Live` (from the repository root) and separately
configured Python credentials; never put provider credentials in Vite settings.
Vite binds **127.0.0.1:5173**, refusing an occupied port instead of silently
choosing another. Stop each server with Ctrl+C.

```powershell
npm test
npm run lint
npm run build
```

Build includes TypeScript checking, then bundles into `dist`. Its default is
**Hosted**, with same-origin API/cookie delivery; development defaults to Local.
`VITE_APP_MODE=Local|Hosted` can select explicitly. Hosted rejects
`VITE_API_BASE_URL` rather than silently using loopback or another origin.
Hosted builds require `VITE_BLOB_ORIGIN` set to the exact HTTPS Blob account
origin; the application publisher supplies it from production configuration.
Tests/lint are separate. `npm run dev` serves source with live updates;
`npm run preview` serves the production build on loopback for inspection,
not as a production server.

### Local production UI measurements

Stop the Vite development server with Ctrl+C first. From the repository root:

```powershell
$env:VITE_APP_MODE = 'Local'
$env:VITE_API_BASE_URL = 'http://127.0.0.1:7071'
npm --prefix .\web run build
npm --prefix .\web run preview -- --port 5173 --strictPort
```

Open **http://127.0.0.1:5173**, using the same browser/Network settings across
rounds. The production bundle avoids React's development-only Strict Mode
effect replay; preview still runs locally and is not Azure hosting.
API configuration is captured when building, not when starting preview.
Remove those two process variables before building for Hosted. Local API bases
must be exact `http://127.0.0.1:<port>` origins.
Use the separately restarted API with a fresh `-MetricsPath` and `-Live` omitted.
The stored-thumbnail milestone requires fresh supported projects in an explicit
fresh Blob namespace; old Proposal/head versions are archives, not readable trial
data. Keep `web-dev` and earlier trial namespaces untouched. For example, after
separate authorization for the browser experiment:

```powershell
.\api\start.ps1 -StorageBackend Blob -BlobNamespace web-019d-thumbnails `
  -MetricsPath "$env:TEMP\collage-019d-$([guid]::NewGuid().ToString('N')).jsonl"
```

Choose another fresh namespace if that example has already been used.
Creating supported saved proposals first requires separate model-call authorization;
this read-only launch does not seed a project or enable paid work.

For an agreed read-only experiment, repeat Projects, reopen the saved project,
view P001 and download its PNG, keeping the first pass separate from two
repeats. Do not create, Send, Continue generation or change the editing source.
Include a cold image load and distinguish history `/thumbnail` requests from
Current collage/modal/download `/preview` requests. For duplicate conversation
GETs, retain Network initiator stacks and the loaded production asset names.
Compare Blob attempts **per route**, not only the grand total: development-only
duplicate requests and browser image reuse can change request counts.
Backend metrics do not establish browser transfer/paint time; retain Network
observations and any timeout/recovery report as the cross-check.

History uses persisted thumbnails; opening a historical modal, Current collage
and Download PNG use the original full-resolution preview. An unavailable
thumbnail stays explicit and can still be opened; it does not silently download
full images for the history list.

### Hosted direct images

Hosted photos, thumbnails, full previews and PNG downloads use short-lived,
read-only Blob URLs supplied by the authenticated API. No application cookie
or identity header is sent to Blob. URLs remain only in page memory; downloads
use a temporary object URL and keep the existing project/proposal filename.
Local image delivery is unchanged.

Already displayed images do not reload when their ten-minute URLs expire.
Opening/downloading an expired asset renews one authorized project batch; a
failed native image gets at most one expiry-related renewal/replacement.
Idle tabs run no renewal timer. Application-session expiry uses the existing
sign-in flow; a Blob error alone remains an image/download error. Refreshing
the page gets fresh metadata/URLs. Copied bearer URLs may remain usable until
expiry after sign-out; never share them or include them in diagnostic artifacts.
Direct cross-origin resource timing fields can be absent or zero without
Timing-Allow-Origin; that does not prove a cache hit or successful transfer.

## What to try

### Built-in load diagnostics

Diagnostic controls are hidden normally. Open the app with `?diagnostics=1`
(or append `&diagnostics=1` to an existing query) before reproducing a problem.
The fixed **Load diagnostics** button opens a dialog with **Download diagnostics**,
including on access/error screens, without adding a row to the page.
The opt-in lasts for this loaded page through in-app navigation, even when the
query disappears; it is not a saved browser preference or an authorization gate.
Recording starts before React/session startup whether controls are visible or not.
The bounded, in-memory report retains the latest 300 events for this document:
safe navigation categories, API start/headers/body completion/failure (including
timeouts/aborts), native image attachment/load/error and browser resource timings.
API responses include validated application/Front Door correlation IDs when
available. Native image failures rely on resource timing and UTC correlation,
not an extra fetch to inspect their headers.

The report excludes raw URLs/query strings, account/project identifiers,
payloads, photo contents, cookies and credentials. It is not automatically
uploaded, persisted or sent to analytics; reload discards it and access loss/
account replacement clears the retained timeline. Image URLs, CORS, source
assignment, concurrency, retries and deadlines are unchanged.
Unsupported observers are reported; unavailable resource status/timings do
not prove server success or absence of a request. Image attachment state can
show immediate decoded reuse without implying another network load.

For a fresh-load problem, enable the controls on **Projects** as above, open the saved project once,
wait for success/failure, then download the report before refreshing again.
Share that file and the observed result for correlation with server logs.
Loading an edited URL starts a fresh page and discards the previous memory
buffer; it cannot recover diagnostics from an earlier page. After a full sign-in
redirect, add the flag again before reproducing. No Console script, code/config
change or browser prototype patch is needed.

### Normal workflows

1. **Projects** (`/`) loads saved IDs, photo counts and canvas dimensions from
   Python. Loading, empty and failed states are distinct; failures offer manual
   retry. API failures never substitute a sample project.
2. **New project** (`/new`): enter a unique ID, select 2-6 JPEG/PNG photos
   (25 MiB each maximum), and choose one of seven presets or integer custom
   dimensions of 1-4096 pixels per side. IDs match Python's lowercase/digit/hyphen
   rules, including reserved Windows-name rejection. Numbered previews retain
   photo proportions. Nothing is uploaded until **Create project**.
3. Creation disables changes/duplicate submission while pending, then navigates
   only after confirmed persistence. Files/settings remain selected on failure
   while setup stays open. Duplicates and uncertain outcomes offer an explicit
   saved-project lookup. A timeout/lost response does not prove rollback:
   check the saved ID before retrying. No automatic POST retries or offline
   success are fabricated.
4. **Saved project** (`/projects/<id>`) independently reloads photos/settings on
   refresh/direct visits, including after backend restart. Default data is in
   `.collage-data-web` in default Local mode, separate from CLI stores.
   Explicit [Blob mode](../api/README.md#development-blob-mode) instead restores
   the same experience from the API's Blob namespace; Vite needs no storage
   credentials or separate backend selector. `.\api\start.ps1 -StorageBackend Blob`
   uses the recorded development account and stable `web-dev` namespace;
   `-BlobNamespace` selects a different workspace. Version-4 project metadata/
   heads need a fresh namespace such as `web-v4` if `web-dev` contains old data;
   preserve old namespaces rather than migrating them. Missing/invalid state and
   photo-load failures are visible. With live requests enabled, describe a
   layout using numbered photos or saved names, then **Send**. The UI shows
   **Understanding your request**, then the saved action/source/photo summary
   and **Creating your layout** when generation is needed. The old preview
   stays visible until a saved baseline is confirmed. Questions and photo-name
   confirmations take ordinary text answers; acknowledgements and exact returns
   to earlier proposals do not invent a generation stage. The composer placeholder
   reflects a pending question or name confirmation. **Enter** sends;
   **Shift+Enter** inserts a newline (IME composition does not submit).
   Answered-question prompts and **Continue generation** are hidden while this
   tab processes its answer or automatically generates. After a confirmed
   layout result, **Current collage** shows a prominent **Updating current
   collage...** overlay while the saved conversation refreshes, then
   **Loading preview P...** until the new image actually loads. The overlay
   dims the existing image during that handoff; errors expose the existing
   refresh/reload recovery instead of leaving the updating spinner running.
   **Current collage** is the saved starting point for edits, not necessarily
   the newest result. Click a historical thumbnail to open its separate modal;
   viewing/closing does not change Current collage. **Edit from this collage**
   explicitly saves the source and a distinct timeline activity, retaining
   later history and learned names. Choose another saved result whenever
   desired, subject to busy/uncertain-state guards. Its smaller helper text is
   attached to that button, not a statement about viewing/downloading, and
   is hidden for **Already current**. **Download PNG** in the
   modal or current panel downloads the exact stored full-resolution image.
   These model-free actions need no `-Live` and require no Accept step;
   Blob mode still accesses Azure storage.
   There are no photo/canvas editing, delete/rename or finalization controls
   in the real workspace.

There is no browser storage or draft autosave. Leaving setup releases temporary
photo URLs and cancels pending requests; server completion after navigation is
still possible. Leaving/refreshing may discard unsaved choices, not saved data.

## Hosted session behavior

The same UI supports Hosted mode, verified offline in 020b but not yet deployed.
Only the generic shell is public. `/api/session` must admit an identity before
projects, images or mutation controls mount. Sign-in/out use fixed same-origin
Easy Auth navigation; the browser stores no application token, private draft or
recovery ledger. Signed-out and access-restricted screens are distinct;
configuration failures offer explicit retry instead of a login loop.

Fetches use same-origin cookie credentials and no-store. Photos, stored
thumbnails, full previews and downloads use that same protected origin, without
SAS/bearer URLs. Requests and native image URLs carry the opaque expected account
key solely to reject an account mismatch, not to choose the owner. Image-load
failure triggers one bounded session check, not an automatic image/model retry.

Authentication loss clears private workspaces/dialogs, text/files and object
URLs; aborts requests/polling; and discards late responses. Saved work remains
safe; server work may still complete. There is no promise to clear an idle
rendered page at the precise server deadline. Logout prompts only for unsent
work or running/uncertain operations. After sign-in/reopen, unresolved work
requires **Check status** before any explicit continuation, with no automatic
upload, interpretation, generation or selection replay. Local keeps its
sign-in-free workflow. Real routing, session lifetime/refresh/removal and
main/guest isolation are 020c deployment acceptance, not mocked-browser results.

Collage studio and navigation share one compact header with hosted **Sign out**;
there is no explanatory storage/backend banner. The desktop workspace uses the available viewport height: the transcript
scrolls inside its panel and Current collage shrinks to leave room for Send,
downloads and photo labels. Below 992px, panels stack and vertical scrolling
can pass from the transcript to the page at its boundary. **View current collage**
beside the Conversation heading scrolls to and focuses the lower preview panel,
without changing the editing baseline or unsent message. The shortcut is hidden
on desktop, where transcript scrolling remains contained. Very short desktop
windows also allow page scrolling rather than clipping those controls.

## Conversation recovery

Opening/reloading reads the saved transcript, current editing baseline, pending
question/confirmation and operation status. It never makes a model request.
Prepared work found on reload requires **Continue generation**; only the
still-active original Send automatically continues its own prepared response.
One submission has one UUID, generated before Send, and at most one automatic
generation POST. Competing sends stay disabled while work is unresolved.

Confirmed `stage_failed`/`stage_timeout` responses automatically reread the
original operation and saved conversation using GETs only. Once consistent
terminal state is loaded, the composer is restored without retrying the stage.
A failed refresh retains the confirmed failure, not an unknown-outcome warning,
and offers **Check status**. Conflicting saved state stays blocked.

On a lost/malformed response or unconfirmed timeout, **Check status** reads the
original operation and saved conversation. Do not resend the prompt to discover
whether it completed. Only confirmed terminal results restore the composer;
an unknown/interrupted claim or missing request stays blocked for inspection.
A lost interpretation response reconciled to prepared work still requires
explicit **Continue generation**. A confirmed failure remains in the transcript;
sending a new prompt is a new, potentially paid attempt.

Choosing a saved collage while a question, naming confirmation or unclaimed
preparation is pending requires confirmation to end that request. Proposed
unconfirmed names are not applied; learned names, history and consumed model
attempts remain saved. The confirmation is bound to the displayed revision,
not permission to abandon any later request. A retired preparation cannot
run through an old Continue action. Running or uncertain work cannot be
abandoned through source selection.

A lost selection response keeps the modal open, blocks competing changes and
offers **Check selection status** (or the existing **Check status**). It reads
the original UUID and conversation; no selection POST is retried. Confirmed
rejections remain visible without switching optimistically. Reopen starts with
the modal closed and restores the saved Current collage/activity; an unresolved
local action stays blocked for inspection. Thumbnails load lazily, modal
focus/Escape behavior is accessible, and image/download failures are visible.
Downloads release their temporary browser object URLs and do not alter state.

At idle, a refresh icon beside the **Conversation** title rereads saved state,
including changes made in another tab. Its tooltip/accessibility label is
**Refresh saved conversation and preview**. The heading stays outside the
scrolling transcript; the icon is disabled or hidden during this tab's request.
Recovery instead offers an explicit **Check status** button beside its message,
with an explanation that it makes no model calls.
If a completed response was received but refreshing the transcript fails, the
UI preserves that confirmed result and explains that the saved conversation
still needs refreshing, rather than calling the mutation outcome unknown.
Successful recovery of the original request is explicitly acknowledged.

Running work is observed with non-overlapping GETs, two seconds apart, for at
most 225 seconds per observation session. Connectivity failure, uncertainty or
completion stops automatic checks; **Check status** starts a fresh observation
session when appropriate. Navigation cancels browser listeners/timers and
ignores stale callbacks, not backend work. Missing/failed preview images are
shown as errors, not an empty project or a fabricated successful result.

## API configuration

The default base is `http://127.0.0.1:7071`; direct requests append `api/projects`
and its detail/photo/conversation/preview routes. Set `$env:VITE_API_BASE_URL` before starting Vite
or building to change it, then restart Vite. Values must be absolute HTTP(S)
URLs without credentials. API addresses are public configuration, never secrets.
There is no Vite proxy, credentialed fetch or redirect following.

JSON/image-download reads are bounded to 20 seconds, local selection POSTs
to 10 seconds, creation to 60 seconds, interpretation
POSTs to 160 seconds and generation POSTs to 220 seconds, including response
body parsing. These are browser deadlines, not promises of model cancellation.
The split JSON POST client sends only prompt/request identity/revision, or a
saved generation revision. Local source actions send only an action UUID,
proposal ID, revision and abandonment-confirmation boolean; strict DTO
parsing rejects malformed responses.
Interpretation accepts only 201/new or 200/duplicate operation responses;
generation and reads require 200. No POST is automatically retried.
Non-JSON host errors and malformed success responses are errors,
not empty lists or saved-project success. Connection errors can mean a stopped
host, incorrect API address or mismatched exact CORS origin. Match alternate
loopback ports using the [API launcher options](../api/README.md).

## Testing and responsive layout

Vitest/Testing Library/jsdom cover real API shapes, setup/create/recovery,
navigation, real stage sequencing, non-generation results, restored Continue,
lost-response/timeout recovery, bounded polling, preview errors, stale-response
cancellation and retired-route rejection. API-client cases cover deadlines including
response parsing, aborts, strict DTOs, host errors and no automatic POST retries.
Workspace cases also cover contextual question/name placeholders, Enter versus
Shift+Enter/composition, preview loading/reload and confirmed-result refresh
timeouts. Local-action cases cover transient modal viewing/focus, confirmed
task abandonment, durable activity, selection failure/response-loss recovery,
and exact PNG download bytes/filename/object-URL cleanup.
If fork workers fail to start on a busy local machine, the same suite
can run with `npm test -- --pool=threads --maxWorkers=1`.
Tests block unmocked fetch/XHR/WebSocket and
browser storage. These are not real browser layout checks; separate local
browser evidence is recorded in phase results, not a checked-in end-to-end suite.

Desktop conversation/current collage are side by side; below 992px they stack and
setup becomes one column. Below 576px navigation wraps. Numbered photo strips
scroll horizontally without cropping. Narrow viewports are not physical-phone
certification.

## Hosting

A future static host serves `dist`, not Vite; React needs no permanent Node
server. Project URLs require an SPA fallback to `index.html`, then React loads
the saved project through the API. Azure Static Web Apps with separate Python
Functions remains a candidate; deployment, authentication and private Blob
persistence are deferred.

Native History API navigation needs no router package.
The UI has no language parser, second renderer or shared photo library.
Assets/fonts/dependencies are served locally, without external telemetry.
Model requests occur only through the explicitly live-enabled Python backend,
never through a browser provider client.
