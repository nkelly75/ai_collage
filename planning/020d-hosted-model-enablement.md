# 020d: Hosted model enablement and user-led acceptance

**Status: Complete and closed with explicit user acceptance on 2026-12-02.**
The user explicitly authorized this brief's configuration/offline work and
narrow live-setting rollout. Agent-driven inference remains prohibited; all
model-driven browser testing and final acceptance belong to the user.
See [execution results](020d_results.md): the setting-only rollout and protected
configuration readback passed; no agent inference was performed. The user
confirmed main/guest hosted workflows, PNG download and final acceptance;
see the [closeout](020d_results.md#020d-closeout-user-accepted-hosted-workflows-2026-12-02).
The user subsequently authorized app-specific organizational sign-in consent
for exactly `openid profile email`. That grant is applied/read back, with
existing guest admission unchanged. Guest sign-in and workflow subsequently
succeeded. Parent-020 closeout and broader pilot remain separate.

## Outcome and boundaries

Enable the existing hosted collage workflow for the main account and existing
approved guest, then leave model calls enabled for those users. Reuse the
existing model integration and application; this is not a new agent, model-
quality evaluation campaign or hosting redesign.

[020c](020c_results.md#020c-closeout-user-accepted-deployment-with-limitations)
is closed with accepted limitations. Preserve HTTP concurrency **16**, maximum
**one instance**, **2048 MiB**, **no always-ready instances**, authentication,
eight-hour fixed sessions/zero refresh grace, ingress, owner isolation, storage
and original photos/archived data. Image delays/503s and unresolved admission/
dispatch behavior remain known limitations, not a prerequisite to reopening
the hosting investigation.

Emma/new-user onboarding and the broader pilot are later work. SAS direct
photo/thumbnail delivery, performance tuning, client queues/retries/timeouts,
async/thread/process changes, shortened-session/guest-removal experiments and
resource cleanup are excluded. Retain the current browser/Python diagnostics
through this phase; do not hide or remove them.

## Existing implementation

- `ConversationSettings.configured()` already gates model dispatch with
  `AI_COLLAGE_LIVE`, and conversation snapshots expose `live_enabled` to the UI.
  The existing workspace already disables/enables Send from that snapshot.
- `FoundryModel` supports the designated hosted managed identity without
  developer-credential fallback. Use the existing endpoint
  `https://nkfoundry26.openai.azure.com/openai/v1/`, deployment `gpt-5.4-mini`
  and existing scoped inference grant. A role readback is not proof of inference.
- Preserve the current interpretation/generation stages, reasoning settings,
  token/correction/deadline limits, durable dispatch/recovery guards and
  no-automatic-network-retry behavior. Models propose metadata/layouts;
  deterministic code still renders original photos.
- Before this increment, deployment, readback, target messages and the
  admission-update guard assumed models were disabled. This increment aligns
  them with the configured steady state so a future deployment does not
  silently reset the live flag.

## Implementation work

1. **Make model enablement explicit persistent configuration.** Add a required
   boolean `liveModelsEnabled` to the existing application configuration and its
   strict validation. Derive `AI_COLLAGE_LIVE` as `"1"`/`"0"` in Bicep and
   readback. Update target/deployment messages and directly dependent guards
   to reflect that configuration, including `access.ps1` preserving the
   configured live mode when used under separate authorization. Support both
   states without a second configuration source or compatibility path.
   The approved production end state is `liveModelsEnabled: true`.
2. **Verify the configuration path offline.** Extend the existing infrastructure
   tests/fake Azure transport for enabled and disabled settings, invalid flag
   types, readback mismatch rejection and preservation of unrelated settings.
   Compile Bicep locally without restore and parse changed PowerShell. Use
   existing targeted test commands; no dependency/toolchain installation or
   unrelated application refactor is expected.
3. **Apply a setting-only rollout after execution approval.** Confirm the exact
   recorded target/identity and current disabled state. Change only
   `AI_COLLAGE_LIVE=1` on `clg-nk75-prod-api` using the supported application-
   setting update path. Preserve every other application setting, capture
   non-secret before/after evidence and read back the enabled state plus
   protected capacity, runtime/deployment, identities, auth/session and ingress.
   Do not run a full infrastructure deployment or republish packages merely
   to change the setting. Application-setting changes may recycle the worker;
   allow for that when handing over.
4. **Document operation and hand over.** Update the operator guide and directly
   related architecture/configuration documentation. Document how to disable
   model calls again by setting the same persistent flag false and narrowly
   applying/readback-verifying `AI_COLLAGE_LIVE=0`, without weakening auth,
   changing capacity or deleting data. Record actual execution in
   `020d_results.md` only when work is performed. Stop for user browser testing;
   configuration success is not a successful live-model result.

Prefer the existing standard CLI/helpers and a documented narrow command over
a new deployment framework. Do not introduce a new application route or
test-login endpoint. Never print/persist access tokens, cookies, credentials
or private request bodies in deployment evidence.

## Autopilot authority and stop conditions

Once this spec is explicitly approved for execution, autopilot may make the
in-scope configuration/tooling/documentation changes, run offline checks and
perform the narrow live-setting change/readback. It must not issue model
requests, scripted conversations, paid preflights or replay trials.
**Agent-driven inference allowance is zero.** The user performs all
model-driven browser testing.

No new runtime call-budget ledger, trial-project restriction or user request
quota is needed for this enablement. Existing per-request model limits remain
unchanged. The user controls ordinary live testing; this brief does not grant
agents an inference allowance during repairs.

Stop and report if enabling requires a new role/service/deployment, changed
identity/endpoint, weakened authentication, application package repair or
unexpected resource changes. Do not substitute keys, developer credentials or
another model, widen permissions, or retry uncertain writes blindly. Follow-up
fixes informed by the user's browser results can be scoped separately.

No Git staging, commits, pushes or branch changes are authorized by this brief.
Leave live mode enabled after successful configuration readback; disable it
only on user direction or an explicitly agreed rollback, not automatically
at the end of the agent run.

## User-led acceptance

The user accepted these criteria:

- Main account can request an initial collage, refine it in conversation,
  view history, download a PNG and reopen the saved project.
- The existing guest can use the same workflow with separate data.
- Existing error/recovery behavior remains available; failures are reported
  honestly without automatic duplicate inference or a quality-evaluation
  campaign. An observed image-delivery failure is recorded under the accepted
  020c limitation, not silently counted as a successful image load.

The agent hands over for those checks and explicit user sign-off. Do not
reproduce the uncompleted 020c session/access checks or require an observed
eight-hour session as an implicit acceptance prerequisite.

**Only user acceptance closes 020d.** Emma's broader pilot and parent-020
closeout remain separate; successful enablement alone does not close either.
