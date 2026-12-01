# 020b: Application authentication and ownership results

**Status:** **Complete and closed with explicit user acceptance on 2026-12-01.**
Application integration was implemented offline on `nkelly/web-deploy`,
followed by the user's successful model-free local smoke check. This closes
the agreed 020b scope, not hosted authentication or live model acceptance.
The [brief](020b-application-authentication-and-ownership.md) owns scope and
acceptance; the [API guide](../api/README.md#local-and-hosted-authentication)
owns the exact implemented configuration contract.

## Implemented boundaries

- [Admission](../api/access.py) requires explicit Local/Hosted execution,
  bounded unambiguous Easy Auth identity parsing, configured tenant/object
  allowlist and exact mutation Origin before storage/model work. Header parsing
  is not authentication; real trusted ingress remains a deployment requirement.
- [Request factories](../api/storage_config.py) pass an immutable owner context
  through project preparation, stores and Blob sessions. Full domain-separated
  SHA-256 owner keys partition records, imported originals, lists, locks, leases,
  operations, history, selections, previews and thumbnails. Another owner's
  namespace is never searched to explain a missing resource.
- [Project metadata](../ai_collage/engine/models.py) and
  [Blob heads](../ai_collage/storage/blob.py) use **version 4**, with saved-owner
  validation. **Layout format stays 3**; conversation/proposal versions,
  deterministic geometry/rendering and immutable publication are unchanged.
  Older data is rejected, not modified or migrated.
- Hosted Blob/Foundry select only the designated managed identity, without
  developer credentials or fallback. The existing model endpoint/deployment,
  prompts, stage limits, accounting and claim/recovery behavior are retained.
  Local CLI/model/development Blob credentials retain their prior behavior.
- [Session UI](../web/src/Session.tsx) admits before private mounting, distinguishes
  expiry/admission/configuration failures and uses fixed Easy Auth navigation.
  Hosted requests/assets use one origin and cookie session; opaque expected-
  identity guards reject account mismatches without selecting an owner.
  Central access loss clears private state/dialogs/drafts/files, revokes URLs,
  aborts requests/polling and discards late responses. No browser persistence,
  automatic renewal, mutation replay or server-cancellation claim is added.
- Logout warns only for unfinished work. Reopened unresolved work requires
  manual **Check status**, then explicit continuation if appropriate. Local
  remains sign-in-free. Vite defaults production to Hosted, supports explicit
  Local preview and rejects invalid/cross-origin Hosted configuration.

## Offline evidence

Existing installed environments were used without dependency changes.
Network/credentials were blocked or replaced with existing scripted/fake seams;
no Azure, Entra, Blob or Foundry service calls were made.

| Check | Result |
|---|---|
| Core Python suite: `.\.venv\Scripts\python.exe -m pytest -q --tb=short` | 739 passed. |
| API/launcher/fake Blob: `.\api\.venv\Scripts\python.exe -m pytest -c .\api\pytest.ini tests\api tests\storage\test_blob.py -q --tb=short` | 335 passed. |
| Final Blob/admission checks: `.\api\.venv\Scripts\python.exe -m pytest -c .\api\pytest.ini tests\storage\test_blob.py tests\api\test_access.py -q --tb=short` | 155 passed, including the final photo-scope and strict head-version guards. |
| UI: `npm --prefix .\web run typecheck`, `run lint`, `test -- --reporter=dot` | Typecheck/lint passed; 100 tests passed across 5 files. |
| Default production `npm --prefix .\web run build` | Hosted bundle built successfully. |
| Production configuration matrix | Explicit Local plus loopback API built; default Hosted built; invalid mode and Hosted cross-origin API base both rejected during build. |

Focused additions cover absent/malformed/ambiguous/oversized identity, foreign
tenant/unlisted administrator, configuration failures, all private route guards,
unsafe-method Origin checks, allowlist removal and account mismatch. Explicit
managed-identity selection is checked for both storage and model paths without
token dispatch; Local provider behavior is preserved.

Two owners create the same project ID with different originals in one fake Blob
container/namespace. Their histories, operations, request/action IDs, Current
collage, full PNGs, thumbnails and leases remain independent. Missing foreign
IDs return normal not-found; a third owner lists nothing. Wrong-owner publication,
copied heads/metadata and unsupported project/head versions fail without
rewriting archive data. Existing suites retain immutable publication, durable
claims, duplicate-dispatch prevention, stage budgets and deterministic workflows.

UI additions exercise public bootstrap, safe empty/HTML 401/403 handling,
non-authentication 403 distinction, account-bound native asset URLs, image-failure
session checks, stale responses, upload cleanup, interpretation/generation/
selection expiry, dialog removal, conditional logout/cancellation and manual
prepared-work recovery without an automatic POST.

Initial regression failures were outdated injected factory signatures after
adding explicit access/provider context; those call sites were updated. New
test-harness failures were corrected using the existing offline asyncio wakeup
fixture and stable browser UUIDs. No dependency installation or service retry
was used to resolve them.

## User-led local smoke

On 2026-12-01 the user reported: "The simple smoke test went smoothly locally.
No chat messages or interaction with the model at this stage."
This satisfies the agreed local integration smoke gate, not live model or
hosted authentication acceptance. No additional service use is authorized.

The user subsequently confirmed there was nothing remaining in 020b and
explicitly accepted the phase on 2026-12-01. No agreed 020b work remains.

The supplied procedure is retained below for reference, not as a request to
repeat the check. It uses existing environments, two PowerShell terminals at
the repository root, and a fresh root:

```powershell
# Terminal 1; keep this environment value for the restart step
$env:AI_COLLAGE_DATA_DIR = Join-Path (Get-Location).Path ('.collage-data-web-020b-' + [guid]::NewGuid().ToString('N'))
.\api\start.ps1 -StorageBackend Local
```

```powershell
# Terminal 2
npm --prefix .\web run dev
```

Open **http://127.0.0.1:5173**. Create a fresh project with 2-6 photos, confirm
originals display without sign-in, reopen from Projects and refresh. Model work
must remain disabled. Stop/restart the API in Terminal 1 with the same
`AI_COLLAGE_DATA_DIR`, then reopen again. Do not add `-Live` or Blob mode for
this check. Stop both servers with Ctrl+C afterward.

## Limits and 020c handoff

No Git writes, deployment/provisioning/discovery/what-if, live service use,
proof-020a edits, resource cleanup, original-photo edits or archive migration
were performed. Small 019 proof adapter call sites were kept consistent with
the current request factory; no historical proof evidence was changed.

020c still owns permanent Entra registration/assignment/consent, trusted
principal provenance and direct-origin/gateway restrictions, service identity
permissions, actual SWA/SPA/image/error routing and fixed eight-hour session/
refresh/removal enforcement. Main/non-admin guest model-free application
isolation must be accepted there, not inferred from these fakes.
Hosted model dispatch and pilot acceptance remain separately bounded 020d work.
No new resources or broader trials are authorized by this record.
