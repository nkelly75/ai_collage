# Long finger: ideas for a future return

Parked ideas from the user, not an implementation plan, priority order or
commitment to further work. The accepted solution is working; these notes
preserve what might be worth revisiting without reopening completed phases.
Any future work needs its own scope and approval.

## Hosting and architecture

### Functions concurrency and scaling

HTTP concurrency 16 helped substantially in practice, followed by user-observed
improvements from delegated SAS direct Blob delivery. The current Functions
baseline is Python 3.12, 2048 MiB, maximum one instance and no always-ready
instances. Images/downloads now bypass Functions; authenticated metadata,
conversation and rendering work still use it.

This mitigated the experience, not fully explained Azure Functions Python
concurrency. Earlier failures included roughly 60-second 503s with no matching
application invocation. Controlled changes implicated HTTP admission/dispatch,
but did not establish an Azure internal cause. HTTP concurrency, Python
executor threads, async offloading and instance count are distinct controls;
16 is not a proven multi-user capacity or overflow guarantee.

If more users justify revisiting this, start from the current SAS-enabled
workload, not the retired image-proxy workload. Use bounded, representative
multi-user checks to understand admission/queueing, Python execution and
rendering pressure; compare concurrency and scale-out separately, with explicit
cost limits and stop rules rather than changing several settings together.
No new load campaign or capacity change is approved by this note.

References: [020c investigation and mitigations](020c_results.md#single-concurrency-1-control-reproduced-the-failure-4-restored),
[hosting diagnostics](020c_results.md#read-only-hosting-diagnostic-pass-after-the-six-photo-failure),
and [020e direct-delivery results](020e_results.md).

### Outcome-led "radical refactor"

The project evolved successfully from layout engine through model-generated
layouts, CLI, local UI and hosted UI. That learning path, and choices about
retaining CLI functionality without maintaining old storage compatibility,
may have left more code or less-clean boundaries than a fresh design needs.
This is a reason to explore, not a finding that the current architecture is
defective.

The interesting experiment would be to **forget the chronology, remember the
working solution**: first capture the capabilities, constraints and practical
integration knowledge that made it work, then recreate the selected
functionality with similar architectural principles but much less code and
cleaner component separation.

Re-evaluate which features and entry points are actually worth retaining before
requiring behavioral parity. Do not automatically preserve every historical
choice, CLI or storage format. Preserve original photos and archived data;
retaining those archives does not require adding compatibility or migrations.
Judge the result against the agreed capabilities, not line count alone.

Starting references: [implemented architecture](../architecture.md),
[current usage](../README.md) and [lessons learned](../LESSONS.md).

## Features

### Model vision

See [007: Image understanding and interactive design](007-image-understanding-and-interactive-design.md).
Keep the existing exploratory discussion as the source rather than duplicating
it here.

### Change a project through conversation

After creation, allow conversational changes to canvas dimensions/aspect ratio,
including pixel dimensions, and adding or removing project photos. Decide the
effects on existing layouts/history when this is scoped.

### Direct layout manipulation

Use the known layout JSON and rendered preview to support dragging photos to
move them and dragging corners to resize them. How graphical edits map to the
recipe and interact with conversation remains a future design decision.

### Project preference controls

UI settings for preferences such as borders, rounded corners and starting with
or without tilts. Distinguish starting preferences from edits to an existing
layout when defining the behavior.

### Reusable personal photo library

Allow a user to upload photos once to their profile/personal library and reuse
them across multiple projects, rather than uploading separately for each
project. Parked for future consideration, not short-term implementation.

## Separate near-term follow-up: proposed 021

Emma's tenant invitation, application admission and user-led testing are tracked
in the bounded [021 onboarding brief](021-emma-onboarding.md), not this feature
backlog. Depending on what she
encounters, read-only operator data inspection could be an optional support
task within 021, not an unconditional prerequisite or a separate campaign.

The [existing inspection notes](020-authentication-and-deployment.md#deferred-operator-data-inspection)
retain the proposed access boundaries. Any role grant or live inspection needs
explicit approval of identity and data scope; this note grants neither.
