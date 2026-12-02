# Repository entry point

Build natural-language collage design around deterministic rendering of original
photos, not AI image regeneration. Read the planning index for current status,
approval gates, and links to phase results; scripted/offline success is not
user sign-off.

Start with the [planning index's current status](../planning/README.md#current-status).
Read other references only as needed for the task; prefer relevant sections
and reuse context already loaded rather than repeatedly reading every entry point:
- [README](../README.md): overview, Quick start, and examples.
- [Architecture](../architecture.md): package boundaries and CLI/web/API flows.
- [CLI guide](../docs/cli-guide.md): workflows, storage, limits, and verification.
- [Layout field guide](../docs/layout-format.md) and
  [JSON Schema](../docs/layout.schema.json): current layout contract.

Working rules:
- Keep documentation focused: the main README is an approachable overview,
  the planning index summarizes status and links, and these instructions hold
  durable rules and references. Keep phase evidence, metrics, and accounting
  in the relevant results record; link rather than repeat them elsewhere.
- Keep active session plans/todos limited to current work; archive superseded
  tracking without changing its outcomes. Compaction handoffs should retain the
  current goal/state, open issues, approval boundaries, next step and essential
  file pointers, not diagnostic chronology, raw logs or expired test budgets.
- Keep [architecture.md](../architecture.md) current when package responsibilities,
  entry points, dependencies or persistence flows change. Describe implemented
  behavior; keep future plans and phase accounting in the planning records.
- Keep [LESSONS](../LESSONS.md) examples and code references current when related
  implementation changes. Discuss new lessons with the user before adding them;
  keep entries concrete rather than turning phase progress into general conclusions.
- Stay within the approved scope and retry/service budgets. Historical plans
  are records, not authorization for new work or current format specifications.
- For approved work in this repository, small task-related UI dependency
  additions/updates may include editing `web\package.json`, running local npm
  installations and updating `web\package-lock.json` without another approval.
  Prefer existing dependencies; avoid unrelated package churn. Major framework
  upgrades, global/toolchain installations and Python-environment changes
  still require separate approval.
- No Git writes without explicit approval; preserve the user's staging,
  history, and branches.
- Development branches may be sequential safety checkpoints rather than parallel
  workstreams. Verify ancestry before an approved direct merge of the latest
  branch into `main`; preserve recorded checkpoint commits when retiring branches.
  See the [branch checkpoints](../planning/README.md#branch-checkpoints).
- Run application code/tests offline unless separately authorized. Do not run
  Foundry experiments or access cloud services implicitly. Preserve original
  photos and pre-existing archived project data.
- Prefer simplicity and one current implementation over backward compatibility:
  there are no existing users requiring legacy support. When an approved change
  benefits from breaking a contract, version it explicitly and move affected
  code, features, tests, examples and documentation forward together. Do not add
  compatibility shims, dual paths or migrations unless explicitly required.
  Preserve old data/evidence as untouched archives; clearly reject unsupported
  versions rather than silently reinterpret them. Bump only affected contracts
  when needed; do not introduce a new layout format for unrelated agent changes.
