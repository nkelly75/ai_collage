# Planning and Implementation History

This is the living index of project direction and planning records.
The [project README](../README.md) is the user entry point; `docs` contains
current usage and contract documentation. Numbered records preserve how the
plans evolved, not competing current specifications.

## Current status

The deterministic local engine uses **layout format 3**. The optional
metadata-only agent supports natural-language proposals and iteration, with
saved replay evidence and offline assessment. See the
[CLI guide](../docs/cli-guide.md) and [layout field guide](../docs/layout-format.md)
for current behavior and contracts.

[008](008-project-lifecycle-and-interactive-iteration.md) is complete and closed;
see [008 results](008_results.md) for evidence and limitations. Records 005,
006, and the 008 smoke-check allowance are closed, not permission for more calls.
Scripted success is not user sign-off.
[007](007-image-understanding-and-interactive-design.md) remains
exploratory; vision, UI, and cloud hosting are not authorized by these records.
[009](009-user-led-natural-language-trial.md) is complete and closed as a learning
iteration; see [009 results](009_results.md).
[010](010-grounded-interpretation-and-human-trials.md) is **complete and closed
as a bounded improvement phase**: grounded names/references, compact task history
and reliable returns, timeout recovery, independent reasoning settings, and
friendlier clarification/error recovery with enlargement fitting. Generation
defaults **low**; interpretation remains **high**, with explicit overrides.

Implementation and evaluation evidence stays in the results records:
[010a](010a_results.md), [010b](010b_results.md), [010c](010c_results.md),
[010d](010d_results.md), [010e](010e_results.md),
[010e third-freeze follow-up](010e_third_freeze_results.md),
[010f](010f_results.md), [010h](010h_results.md) and the separately authorized
[010h replay follow-up](010h_replay_results.md). Those passes are closed;
earlier evidence remains unchanged.

[Trial 03](010g_results.md) exposed recovery problems.
[Human-led trial 04](010g_trial04_results.md) stopped for the phase handoff after
accepting P007 and continuing through P010. It demonstrated useful progress,
including clarification continuation and editing an older proposal, while
retaining evidence of naming friction and an unintended spatial edit.
A final approved prompt-only depth/position clarification has not been
live-retested. Further work needs separate approval; neither an accepted image
nor phase closure establishes general reliability. The blueprint's broader
Phase 1 is not complete.

[011: Interpretation and naming reassessment](011-interpretation-and-naming-reassessment.md)
is reviewed and closed; see [011 results](011_results.md).
The recommendation keeps separate interpretation and layout stages, with
task-local model-led binding and deliberately confirmed durable labels.
The selected direction was separately approved and implemented in 012;
the review itself did not authorize implementation or live evaluation.

[012: Model-led references and confirmed names](012-model-led-references-and-confirmed-names.md)
is **successfully completed and closed with the user's sign-off**.
One natural-language confirmation gate precedes durable teaching and any
associated edit; ordinary resolvable edits proceed directly.
See [012 results](012_results.md) for verification and the simplicity trade-off.
The [replay follow-up](012_replay_results.md) and
[return repair/retest](012_return_repair_results.md) retain their separate
outcomes and closed budgets. [Human-led trial 05 / phase closeout](012_trial05_results.md)
records the user's positive reliability/predictability feedback and acceptance
of the final compliment blip; see its [collage story](012_result_05.png).
This closes the bounded phase, not general reliability or broader Phase 1.
The user will handle the commit; further trials, refactoring and branch
integration are not initiated by this closeout.

[013: Branch correctness and security review](013-branch-correctness-and-security-review.md)
is **executed and closed**. It compared committed
`nkelly/plan-010` with `nkelly/llm-wip-1` as a traditional correctness/security
review, not another design reassessment. [013 results](013_results.md) record
one repaired/re-reviewed correctness defect and no confirmed security
vulnerabilities. The user subsequently committed and merged that work onto
`nkelly/llm-wip-1`; further work needs separate approval.

[014: Correctness and security review before main](014-main-readiness-review.md)
is **executed and closed**. It compared committed `nkelly/llm-wip-1` against
`main`; [014 results](014_results.md) record two surgically repaired/re-reviewed
correctness defects and no confirmed security vulnerabilities. The user committed
that work before 015. Mechanical package refactoring was excluded from 014
and completed separately in 015; no merge was performed as part of that review.

[015: Behaviour-preserving package restructuring](015-behaviour-preserving-package-restructure.md)
is **implemented and closed offline**. The structure separates `engine`,
`agent`, `evaluation` and `cli`, with corresponding test directories.
[015 results](015_results.md) record preservation of all 588 existing cases,
four added boundary checks and unchanged instructions/contracts/command help.
The separately authorized [01-05 replay follow-up](015_replay_results.md)
is also complete and closed; all five completed with their requested edits
and exact-return behavior verified. The user committed this checkpoint.

[016: Human-led trial 06](016-user-led-natural-language-trial.md) is a short
user-run guide with create/chat/resume commands and three suggested starter
prompts. The user reached P009 after a separately approved offline
evidence-handoff repair; see [016 observations and repair](016_results.md).
The three-task policy is unchanged. The trial is not closed or an Autopilot
assignment; further Copilot-initiated live work requires separate authorization.

[017: Conversational photo identity memory](017-conversational-photo-identity-memory.md)
is **successfully completed and closed with the user's sign-off**.
The latest separately authorized replay completed all ten
objectives after a focused assessment repair. The subsequently authorized full
offline regression passed; earlier stopped runs are preserved.
Human-led `p17-human-07` then exposed a numeric multi-mapping validation defect;
its narrow offline repair and full regression passed. The user-led trial
reached P012 with live confirmation of the repair, listing, confirmed
reassignment, forgetting and fresh re-learning without stale-name reuse.
See [017 results](017_results.md).
It adds automatic learning of clear user-supplied identities, natural-language
listing/correction/forgetting, and protection against forgotten names resurfacing
from old evidence. All replay passes and their unused allowances are closed; further fixes
or Copilot-initiated live evaluation require separate authorization. This closes
the bounded phase, not general reliability or broader Phase 1.
The user subsequently merged `nkelly/llm-wip-1` into `main`; see the
[integration note](017_results.md#integration-into-main).

[018: Local conversation-and-preview experience](018-local-conversation-and-preview.md)
is **complete and closed for the agreed local workflow**. It records the UI
direction, completed subphases, tooling approval gates and separately deferred
cloud-persistence work; it is not blanket authorization for that follow-up.
[018a](018a-frontend-tooling-and-ui-skeleton.md) is complete and closed with the
user's acceptance as a starting prototype; see [018a results](018a_results.md).
[018b](018b-local-functions-tooling-and-skeleton.md) is complete and closed
following the user's manual connectivity verification;
see [results and limits](018b_results.md).
[018c](018c-persistent-project-flow.md) is **successfully completed and closed
with the user's manual testing and sign-off** for the agreed create/save/list/reopen flow;
see [results and limits](018c_results.md).
[018d: Behavior-preserving stage extraction](018d-behavior-preserving-stage-extraction.md)
is **successfully completed and closed with the user's acceptance** following
the full offline gate and approved bounded live replay pass;
see [results and limits](018d_results.md).
The replay allowance, including unused calls, is closed.
[018e: Real conversation and previews](018e-real-conversation-and-previews.md)
is **successfully completed and closed with the user's manual testing and sign-off**;
see [results and limits](018e_results.md). Its live allowance is closed.
[018f: Current collage, history and download](018f-current-collage-history-and-download.md)
is **successfully completed and closed with the user's manual testing and
sign-off**, including the requested retirement of the scripted prototype.
Historical viewing, editing-source selection and PNG download use real saved
projects, without web acceptance. See [018f results](018f_results.md).
[018g](018g_results.md) is **satisfied and closed by the accumulated testing
and user's acceptance**, without an additional trial. This closes the bounded
018 local experience; storage/cloud work requires a separate scope and approval.

[019: Storage abstraction and Blob persistence](019-storage-abstraction-and-blob-persistence.md)
is **complete and closed for bounded 019a-019d with user acceptance**;
Azure hosting and authentication remain separate work. The
[019a brief](019a-initial-local-storage-extraction.md) bounds an offline
create/list/reopen/photo extraction, now complete and closed following offline
verification and user acceptance; see [results](019a_results.md).
019b proves that slice against Blob, 019c completes web persistence and 019d
finishes development launch convenience and measured performance work. Initial development
[infrastructure](../infra/README.md) has been deployed with separate approval;
019b's API-only implementation is separately approved and implemented;
see [results](019b_results.md) for offline and successful real-account proof.
019b is complete and closed with explicit user acceptance; the manual repetition
was waived. [019c](019c-complete-web-persistence.md) is complete and closed
following offline verification, its separately approved model-free real-account
proof and successful user-led web testing with explicit acceptance.
See [019c results](019c_results.md). 019d's launcher convenience and
[opt-in request diagnostics](../api/README.md#lightweight-local-request-metrics)
are approved and implemented offline. First user-led measurements identified
expensive Blob read fan-out and a browser timeout. The approved small patch
extends ordinary reads to 20s and removes duplicate metadata/head reads;
the production-UI repeat is complete, with
[initial results and improvement candidates](019d_results.md).
The
[read-path and stored-thumbnail brief](019d-measured-read-and-thumbnail-improvements.md)
is **complete and closed**, following offline verification, fresh-project
browser testing and the user's explicit closeout request. See the
[results](019d_results.md) for controlled reductions, real-photo thumbnail
measurements and production request observations. This closes overall 019,
not authenticated deployment. Optional performance follow-ups are deferred;
further implementation and live measurements require separate approval.

[020: Authentication and deployment](020-authentication-and-deployment.md)
is **complete and closed with user acceptance on 2026-12-02**, covering numbered
subphases 020a-020e; see the
[parent closeout](020-authentication-and-deployment.md#parent-closeout-2026-12-02).
Deferred pilot/operator work is not an unfinished subphase or fresh execution
approval. [The design](../auth-deploy.md) records
personal Microsoft accounts, explicit admission, the cookie approach and the
proposed SWA/Front Door/Functions arrangement. The
[020a isolated proof brief](020a-hosting-and-authentication-proof.md) has
user-accepted gates 1, 2 and 3 with documented limitations; see the
[gate 2 closeout](020a_results.md#gate-2-closeout-user-accepted-learning-result)
for evidence and unperformed checks. Gate 2 established the direct-host
secretless main/guest authentication arrangement, not final gateway compatibility.
The checker/manifest now records that limited acceptance without fake missing
passes. [Reduced gate 3 preparation](020a_results.md#gate-3-preparation-completed-offline)
is complete. [Gate 3 execution](020a_results.md#latest-gate-3-browser-results-2026-11-30)
deployed/finalized the gateway and passed negative boundaries using the
pinned, proof-local official SWA CLI. Main/guest results include the successful
repaired 60-second request; the user explicitly
[closed gate 3 successfully](020a_results.md#gate-3-closeout-user-accepted-successful-proof)
with documented limitations.
Two-worker experiments are excluded. The separately authorized
[cloud retirement](020a_results.md#cloud-retirement-2026-12-02) has verified
Entra cleanup and actual Azure group absence. The separately authorized
`infra\proofs\020a` source removal is complete; historical results and external
evidence remain preserved. Production tooling lives under `infra\application`.
The source was removed in
[`dd1a10c`](https://github.com/nkelly75/ai_collage/commit/dd1a10c2bc8bdf098a3446b45ccc91682ff15ab6);
the last retaining commit is
[`c10e542`](https://github.com/nkelly75/ai_collage/tree/c10e542750cc13f32483f6cc5caf458a884cc8fc/infra/proofs/020a),
which can be used to browse the retired proof package.
Git staging and commits remain user-controlled.
[020b: Application authentication and ownership](020b-application-authentication-and-ownership.md)
is **complete and closed with explicit user acceptance** following offline
verification and successful user-led model-free local smoke; see
[results](020b_results.md). Subsequently authorized guest-array/logging
afterthoughts and offline monitoring preparation are recorded there separately
for review, not inferred accepted from the original closeout.
Real deployment, trusted ingress, service
permissions and session-policy enforcement remain separately gated in 020c.
[020c: Real application deployment](020c-real-application-deployment.md)
is **complete and closed with explicit user acceptance and limitations**; see
[results](020c_results.md) and the [operator guide](../infra/application/README.md).
The real application is deployed with HTTP concurrency **16/one instance**,
2048 MiB and no always-ready instances; models were disabled at 020c closeout.
The user accepts
intermittent image delays/503s and unresolved overflow/admission behavior
without another load-test campaign; 16 is not a proven overflow fix. Remaining
hosted main/guest and temporary session/guest-removal checks were not completed
and are not claimed as passes. Retain scoped diagnostics through 020d; later
hiding/disabling must be reversible and configuration-driven. Revisit short-lived SAS
direct-to-storage image delivery after model-enabled functionality, not UI
queue/retry machinery or another hosting experiment now.

[020d: Hosted model enablement and user-led acceptance](020d-hosted-model-enablement.md)
is **complete and closed with explicit user acceptance on 2026-12-02**; see
[results and closeout](020d_results.md#020d-closeout-user-accepted-hosted-workflows-2026-12-02).
Main/guest hosted workflows and PNG download are user-confirmed. Live mode
remains enabled; persistent configuration keeps future deployments aligned.
Historical image-delivery limitations and diagnostics are retained; subsequent
020e acceptance is recorded separately below. Emma/pilot onboarding remains separate.
On 2026-12-02 the user also observed natural session expiry and easy sign-in
again, accepting session handling as good enough for now; see the
[results](020d_results.md#natural-session-expiry-and-sign-in-user-observation-2026-12-02).
This is normal-use evidence, not a measured expiry-boundary or revocation test.

The separately approved [UI cleanup before 020e](020_ui_cleanup_results.md)
removes the explanatory banner, consolidates hosted Sign out, restores the
desktop viewport budget and makes diagnostic controls URL-opt-in. It is
complete and user-accepted following publication; its evidence remains in that
record rather than being inferred from static verification.

[020e: Direct Blob image delivery](020e-direct-blob-image-delivery.md) is
**complete and closed with user acceptance on 2026-12-02**: reliability-first
direct image/download reads, ten-minute read-only URLs and automatic renewal.
Functions/SWA publication followed successful offline checks.
[Execution results](020e_results.md) record delivery and successful user-led
conversation, PNG download, idle-expiry renewal and guest-browser observations.
No required checks or numbered 020 subphases remain open.

[021: Emma's onboarding and a small invited pilot](021-emma-onboarding.md) is
the only active phase: the guide/PDF is refreshed and the small mobile UI update
is published and user-accepted; reusable add-one-guest tooling awaits review.
Invitation, guest cloud preview/apply and Emma's normal-use feedback remain
separately gated; see [results](021_results.md).

Deferred [operator data inspection](020-authentication-and-deployment.md#deferred-operator-data-inspection)
would support pilot diagnosis using container-scoped read-only access,
tenant/object-ID-to-storage lookup and privacy-safe log correlation. It is
future operational work, not authorization to grant access or inspect data now.

## Branch checkpoints

Recorded on 2026-12-02, before the final mobile/onboarding housekeeping
commit. These branches were sequential safety checkpoints, not independent
workstreams:

| Branch | Recorded checkpoint commit |
|---|---|
| `nkelly/web-local` | `d4778dd9af40c7cae6b67edee15a1d47463bd4f2` |
| `nkelly/web-deploy` | `d9afcec752facfeaf7ac8a8872aa30a872cafe2f` |
| `nkelly/web-perf` | `cb694ea34bb321eba9b4d95f5560ca38fe0499ba` |

Ancestry was verified as `main` -> `web-local` -> `web-deploy` -> `web-perf`.
The final mobile/onboarding work was committed and pushed on `nkelly/web-perf`
as `a67e9048fb9258633baf3d8040a5a2524f5fca81`. On 2026-12-02, the user
fast-forwarded local `main` directly to that commit, retaining all earlier
checkpoint commits without intermediate merges.

Before this documentation update, the working tree was clean and local `main`,
`nkelly/web-perf` and `origin/nkelly/web-perf` matched; local `main` was 23 commits
ahead of `origin/main`. Pushing `main` and deleting checkpoint branches remain
pending and user-controlled. The historical hashes above remain reachable
through `main`; this documentation follow-up does not change those checkpoints.

## Planning records

Numbering is reading order, not phase numbering. These records are snapshots
as retained here: some already include execution notes and later clarifications,
and record 003 spans several feature increments.

| Record | Status and role | Original location |
|---|---|---|
| [001: Project blueprint](001-project-blueprint.md) | Living product vision, architectural direction, and broad sequencing; not an incremental progress tracker. | `ai_collage_builder_project_blueprint.md` |
| [002: Phase 1 offline foundation](002-phase-1-offline-foundation.md) | Step 1 completed; Step 2 outlined but unapproved. Preserves the original format 1 contract and guardrails. | `phase_1_implementation_plan.md` |
| [003: Layout evolution](003-layout-evolution.md) | Implemented borders, cover framing, rounded corners, and tilt, plus format 2 reconciliation and visual-demo decisions. | `docs\layout-decisions.md` |
| [004: Engine refactoring](004-engine-refactoring.md) | Completed format 2 brief, verification, example-equivalence evidence, reviewer outcomes, and retry accounting. | `docs\engine-refactoring-spec.md` |
| [005: Model-connected layouts](005-model-connected-layouts.md) | Closed implementation/evaluation record. See the [checkpoint A handoff](005-model-connected-layouts.md#authorized-six-round-follow-up-handoff); checkpoint B remains unstarted and unapproved. | New planning record. |
| [006: Simplification and repeatability](006-simplification-and-repeatability.md) | Closed revised pass: swap fix and prompt simplification. See [006 results](006_results.md) for replay evidence and limitations. | New planning record. |
| [007: Vision for photos and collage feedback](007-image-understanding-and-interactive-design.md) | Exploratory vision ideas: preview understanding plus human feedback, photo descriptions and subjects; colour/contrast analysis lower priority. No implementation authorized. | New discussion record. |
| [008: Project lifecycle and interactive iteration](008-project-lifecycle-and-interactive-iteration.md) | Complete and closed. See [008 results](008_results.md) for implementation and verification evidence. | New planning record. |
| [009: User-led natural-language trial](009-user-led-natural-language-trial.md) | Complete and closed as a learning iteration; see [009 results](009_results.md). Follow-up proposed in 010. | New planning record. |
| [010: Grounded interpretation and continued human trials](010-grounded-interpretation-and-human-trials.md) | Complete and closed as a bounded improvement phase; tracker links implementation, evaluation and human feedback. | New planning record. |
| [010a: Grounded photo references](010a-grounded-photo-references.md) | Implemented and closed with live sanity follow-up; see [010a results](010a_results.md). | First 010 stage. |
| [010b: Compact history and reliable returns](010b-compact-history-and-reliable-returns.md) | Implemented and closed with live sanity follow-up; see [010b results](010b_results.md). | Second 010 stage. |
| [010c: Timeout recovery and reasoning-trial preparation](010c-timeout-recovery-and-reasoning-trials.md) | Implemented and closed offline; see [010c results](010c_results.md). Integrated review and separate authorization precede live trials. | Third 010 stage. |
| [010d: Bounded reasoning evaluation](010d-bounded-reasoning-evaluation.md) | Executed and closed; see [010d results](010d_results.md). Low generation promising; interpretation issues remain. No default change. | Evaluation follow-up, before exploratory human trials. |
| [010e: Interpretation fixes and frozen comparisons](010e-interpretation-fixes-and-second-freeze.md) | Both passes closed; see [first results](010e_results.md) and [third-freeze results](010e_third_freeze_results.md). Low generation recommended for review; no default change or further calls. | Follow-up to 010d; later interpretation comparison remains separate. |
| [010f: Interpretation efficiency and reasoning comparison](010f-interpretation-reasoning-comparison.md) | Executed and closed; see [010f results](010f_results.md). Generation defaults low with high override; interpretation remains high. | Follow-up to 010e; further trials/default changes need approval. |
| [010g: User-led natural-language trial](010g-user-led-natural-language-trial.md) | Trials [03](010g_results.md) and [04](010g_trial04_results.md) stopped; trial 04 includes accepted P007 and later challenges. | Human-led evidence; further trials require separate approval. |
| [010h: Useful, recoverable progress](010h-useful-recoverable-progress.md) | Implemented and verified offline; [results](010h_results.md), [live replay follow-up](010h_replay_results.md) and [human feedback](010g_trial04_results.md) recorded separately. | Bounded pass and replay follow-up closed. |
| [011: Interpretation and naming reassessment](011-interpretation-and-naming-reassessment.md) | Review complete; [results](011_results.md) recommend a simpler boundary and explicit durable naming. | Selected direction separately approved and implemented in 012. |
| [012: Model-led references and confirmed names](012-model-led-references-and-confirmed-names.md) | Successfully completed and closed with user sign-off; see [results](012_results.md). | Separate [replay](012_replay_results.md), [return repair/retest](012_return_repair_results.md) and [human-led trial 05 / closeout](012_trial05_results.md) evidence; commit remains user-managed. |
| [013: Branch correctness and security review](013-branch-correctness-and-security-review.md) | Executed and closed; see [results](013_results.md). | Full branch delta reviewed; one correctness repair/re-review, no confirmed security vulnerabilities. Subsequently committed/merged by the user. |
| [014: Correctness and security review before main](014-main-readiness-review.md) | Executed and closed; see [results](014_results.md). | Full main-to-target delta reviewed; two correctness repairs/re-review, no confirmed security vulnerabilities. Subsequently committed by the user; no merge during the review. |
| [015: Behaviour-preserving package restructuring](015-behaviour-preserving-package-restructure.md) | Implemented and closed offline; see [results](015_results.md). | Engine/agent/evaluation/CLI and mirrored tests; separate [01-05 replay follow-up](015_replay_results.md) also complete and closed. Checkpoint committed by the user. |
| [016: Human-led trial 06](016-user-led-natural-language-trial.md) | User reached P009 after the repair; not an Autopilot assignment. | [Observations and separately approved offline evidence-handoff repair](016_results.md); three-task policy unchanged. Human-led continuation remains separate. |
| [017: Conversational photo identity memory](017-conversational-photo-identity-memory.md) | Successfully completed and closed with user sign-off; replay and offline regression passed, including the numeric-mapping repair. | See [017 results](017_results.md); human-led `p17-human-07` reached P012 with the repair and memory lifecycle live-confirmed. Copilot replay allowances stay closed; subsequently merged into `main` by the user. |
| [018: Local conversation-and-preview experience](018-local-conversation-and-preview.md) | Complete and closed for the agreed local workflow; 018g satisfied by accumulated testing and user acceptance. | See the [018 tracker](018-local-conversation-and-preview.md); storage/cloud readiness remains separately scoped. |
| [018f: Current collage, history and download](018f-current-collage-history-and-download.md) | Successfully completed and closed with manual sign-off and user-approved Demo retirement; [results](018f_results.md). | Simplified real-project workflow; future trials and Git writes remain separately authorized. |
| [018g: Accumulated end-to-end validation](018g_results.md) | Satisfied and closed by existing user testing, focused fixes and acceptance; no repeated trial. | Closeout record, not a new implementation brief or model allowance. |
| [019: Storage abstraction and Blob persistence](019-storage-abstraction-and-blob-persistence.md) | Complete and closed with user acceptance for 019a-019d. | Local/Blob persistence and measured performance complete; authentication and Azure hosting remain separate work. |
| [019a: Initial local storage extraction](019a-initial-local-storage-extraction.md) | Complete and closed following offline verification and user acceptance. | See [results](019a_results.md); real Blob proof follows separately in 019b. |
| [019b: Initial Blob integration](019b-blob-storage-implementation.md) | Complete and closed with explicit user acceptance; manual API repetition waived. | [Results](019b_results.md) record successful offline and separately approved real-account proof and closeout. [Infrastructure record](019b-initial-blob-integration.md) retains deployment facts. |
| [019c: Complete web persistence](019c-complete-web-persistence.md) | Complete and closed after offline/real-account verification and user acceptance. | [Results](019c_results.md); complete locally hosted web workflow with Blob persistence. |
| [019d: Performance results](019d_results.md) | Complete and closed with user acceptance following offline/browser verification. | Preserved raw evidence, controlled transport reductions, real-photo thumbnails and production request observations. |
| [019d: Measured reads and stored thumbnails](019d-measured-read-and-thumbnail-improvements.md) | Complete and closed with user acceptance. | Metadata-only snapshots, targeted image reads, bounded GETs and stored thumbnails; later optimization remains separate. |
| [020: Authentication and deployment](020-authentication-and-deployment.md) | Complete and closed with user acceptance on 2026-12-02; all numbered subphases 020a-020e are closed. | [Parent closeout](020-authentication-and-deployment.md#parent-closeout-2026-12-02); broader pilot/operator work remains separately scoped. |
| [020a: Hosting and authentication proof](020a-hosting-and-authentication-proof.md) | Complete and closed with documented limitations; cloud/Entra retirement and proof-source removal are complete. | [Gate 3 closeout](020a_results.md#gate-3-closeout-user-accepted-successful-proof) and [retirement](020a_results.md#cloud-retirement-2026-12-02); historical evidence retained. |
| [020b: Application authentication and ownership](020b-application-authentication-and-ownership.md) | Complete and closed with user acceptance; later hosted configuration/workflow outcomes are recorded in 020c/020d. | [Results](020b_results.md); real API/UI admission, owner-scoped persistence and session/recovery UX. |
| [020c: Real application deployment](020c-real-application-deployment.md) | Complete and closed with explicit user acceptance and limitations; HTTP concurrency 16/one instance applied, models disabled at closeout. | [Results](020c_results.md); [operator guide](../infra/application/README.md). Image delays/503s remain accepted limitations; remaining hosted/session/access checks are uncompleted, not passes. |
| [020d: Hosted model enablement](020d-hosted-model-enablement.md) | Complete and closed with explicit user acceptance on 2026-12-02; main/guest workflows and PNG download confirmed. | [Results](020d_results.md); live mode enabled, zero agent inference calls. Historical limitations/diagnostics retained; subsequent image delivery is recorded in 020e. |
| [020e: Direct Blob image delivery](020e-direct-blob-image-delivery.md) | Complete and closed with user acceptance on 2026-12-02. | [Results](020e_results.md); direct images/downloads, on-demand idle-expiry renewal and positive guest feedback in Brave. |
| [021: Emma's onboarding and a small invited pilot](021-emma-onboarding.md) | Active: offline guide/PDF and reusable admission-helper drafts for review; no cloud execution authorized. | [Results](021_results.md); invitation/admission and user-led feedback follow separate approval. |

Historical status statements, instructions, and budgets apply only to their
recorded increments. They do not authorize new implementation, service calls,
or additional retries. Historical commands and JSON examples are not current
usage instructions; use the current guides linked above.

## Blueprint reconciliation

The blueprint evolves when architectural direction changes; this index and
the numbered briefs/results track incremental work. The important changes
from the original proposal are:

| Original proposal or assumption | Current position |
|---|---|
| Pillow was a proposed renderer. | Pillow is implemented, with strict Pydantic contracts and deterministic geometry/rendering. |
| One master layout JSON with element IDs, `source_image_id`, `src`, `z_index`, and reserved `crop_pan`. | Format 3 recipes use centre coordinates, stable `photo_id`, back-to-front `layers`, explicit whole/cover modes, and cover-only `crop`. Saved snapshots separate authored `recipe` from derived `geometry`; asset paths belong to project metadata. |
| Independently shaped frames and pan/zoom waited for a future graphical UI. | Cover frames and pan/zoom already work through JSON recipes. Graphical controls remain future work; outside borders and rounded corners are also implemented. |
| Image-background fitting was unresolved, and the draft used `expand=True` for rotation. | An ordinary lowest photo layer supplies an image background. Tilt uses centre-preserving rotation and validated sampled footprints; angles are -10 to +10 degrees, not the draft schema's -15 to +15. |
| Phase 1 included model-generated layouts and durable conversations. | Offline foundation, durable conversations, and fixed checkpoint A layout/refinement/acceptance cases now pass. Phase 010 improved grounding, navigation and recovery; human trial 04 produced an accepted image. General reliability and broader Phase 1 sign-off remain outstanding. |
| Captions, shadows, UI, and authenticated cloud deployment were envisioned. | React UI, Functions-backed persistence and private authenticated Azure deployment are implemented and accepted within bounded 018-020 scope; captions and shadows remain unimplemented. Historical model names and cost estimates are not verified current selections or prices. |

Format 1 and 2 saved projects remain untouched archives, not loadable or migrated by
the current CLI. Their PNGs remain viewable. Current reproduction instructions
use a fresh data root and the converted example recipes.

## Retained direction

The product goal remains natural-language layout creation and refinement
without regenerating source photos. One metadata-only Microsoft Agent Framework
for Python agent calling a Microsoft Foundry model is the intended experiment;
ordinary code retains validation, geometry, rendering, and project persistence.
The current agent uses the existing `gpt-5.4-mini` deployment; native schema
transport and validated proposals have been exercised in bounded evaluations
and human-led trials. Model-generated geometry can still require corrections;
future evaluation needs separate approval.

React + TypeScript + Vite provides the UI, with backend-rendered previews.
Local UI/Functions and private Blob persistence remain supported. The accepted
Azure deployment has explicit admission, per-user ownership, managed-identity
service access and direct Blob image delivery with short-lived grants.
The local development-owner namespace is not authentication.
[auth-deploy.md](../auth-deploy.md) retains design rationale and historical handoff;
[architecture.md](../architecture.md) and current guides describe implemented behavior.

## Future phases

### Deferred follow-ups after 020

The former after-019 hosting sequence is complete through 020a-020e, within the
recorded acceptance boundaries. No new phase or execution is implied by closure.

Emma's onboarding and user-led testing are tracked in
[021](021-emma-onboarding.md), currently authorized for offline preparation
only. Read-only operator data inspection could be an optional support task if
her experience calls for it, not an onboarding prerequisite. Existing
[inspection notes](020-authentication-and-deployment.md#deferred-operator-data-inspection)
retain the separate access/inspection approval boundaries.

[Long finger](LongFinger.md) captures the user's parked scaling, architectural
refactor and feature ideas without making them active work. Optional
fresh-resource redeployment also remains separately scoped; direct Blob delivery
is already implemented, not an outstanding optimization.
Historical unperformed checks and broader blueprint sign-off are not
retroactively satisfied by bounded 020 closure.

### Brief and approval conventions

Add a new numbered brief for each substantial phase, keeping its path stable
through proposal, approval, implementation, and completion. Each brief should
state its status, scope and exclusions, prerequisites and decisions, acceptance
criteria, guardrails, retry/service budgets, and links to relevant earlier
records and current documentation. Approval boundaries must be explicit.

Close an implemented brief with its final status and a link to a separate
results record for evidence, outputs, limitations and budget accounting, then
retain it as a snapshot. Older records may contain their execution history inline.
Later phases update the
current guides and this index rather than rewriting earlier plans to match
new behavior. Neither an unapproved outline nor a previous phase's unused
allowance grants permission to start the next phase.
