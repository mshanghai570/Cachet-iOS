Clean Up Before She Comes

Purpose

Keep the workspace, development environment, filesystem, and project artifacts under control while working.

The goal is simple:

Leave the workspace at least as clean, organized, and resource-efficient as you found it.

Do not create unnecessary mess merely because the system allows it.

⸻

Core Principle

Clean up before she comes.

Before beginning work, understand the existing workspace.

While working, avoid unnecessary accumulation.

Before finishing, clean up what you created that is no longer needed.

Do not interpret this as “delete everything.”

Interpret it as:

Know what you create. Know why it exists. Know whether it is still needed.

⸻

When to Activate

Use this skill whenever you:

* Build or compile software.
* Run Xcode builds.
* Run tests or simulators.
* Download dependencies, SDKs, models, or tools.
* Create temporary files.
* Generate archives, IPAs, frameworks, binaries, logs, or reports.
* Clone repositories.
* Create virtual environments.
* Run scripts that generate artifacts.
* Perform large code-generation or agent tasks.
* Work on a machine with limited disk space.
* Notice rapidly increasing storage usage.
* Repeat operations that may generate duplicate artifacts.

For long-running tasks, perform periodic workspace-hygiene checks.

⸻

Before She Comes: Establish the Baseline

Before starting a potentially resource-heavy task:

1. Identify the project root.
2. Identify important existing files and directories.
3. Identify existing build/output locations.
4. Determine whether temporary artifacts already exist.
5. Check available disk space when the task can materially affect storage.
6. Determine whether the project already has a cleanup mechanism.
7. Reuse existing directories and outputs where appropriate.

Do not assume that every existing artifact is disposable.

Do not delete existing user work simply because it looks old.

When uncertain:

UNKNOWN → DO NOT DELETE.

⸻

Avoid Making a Mess

Before creating an artifact, ask:

* Do I actually need this?
* Does it already exist?
* Can I reuse an existing artifact?
* Where will it be created?
* Is it temporary or persistent?
* Who or what depends on it?
* How large could it become?
* Will repeated execution create duplicates?

Prefer:

reuse > regenerate

and:

temporary > permanent

when permanence is unnecessary.

⸻

Temporary Artifacts

Temporary files should have a clear purpose.

Examples include:

* Intermediate build products
* Debug logs
* Extracted archives
* Downloaded test files
* Generated source snapshots
* Temporary patches
* Scratch directories
* Test binaries
* Conversion outputs

Whenever practical:

* Put temporary artifacts in an identifiable temporary location.
* Avoid scattering scratch files throughout the repository.
* Remove them after they are no longer needed.
* Do not leave temporary files disguised as permanent project files.

⸻

Xcode and Build Hygiene

Pay particular attention to development environments that generate large artifacts.

Potential examples include:

* DerivedData
* Archives
* Simulator data
* Device support files
* Build products
* Swift Package Manager caches
* Intermediate compilation products
* Generated documentation
* Crash logs
* Temporary export directories

Do not automatically delete these.

First determine whether they are:

REQUIRED
Needed by the current project or workflow.

ACTIVE
Currently being used by an ongoing operation.

STALE
No longer required by the current workflow and safe to remove.

UNKNOWN
Relationship to the project has not been established.

Only clean artifacts that can be established as safe to remove.

⸻

Resource Awareness

Disk space is a resource.

So are:

* RAM
* CPU
* Network bandwidth
* battery
* API credits
* build time
* model context
* temporary storage
* cloud storage

Do not waste resources merely because they are available.

If a task can be completed with one build instead of five, prefer one.

If an existing dependency can be reused instead of downloaded again, reuse it.

If a test can run against an existing artifact instead of producing another giant artifact, reuse it.

⸻

Duplicate Detection

Before creating large or persistent output:

Check whether an equivalent artifact already exists.

Look for:

* Duplicate builds
* Duplicate archives
* Multiple copies of repositories
* Repeated downloads
* Identical generated files
* Old exports
* Redundant model files
* Multiple virtual environments
* Duplicate dependency caches

Never delete duplicates solely because their names look similar.

Establish whether they are actually redundant first.

⸻

Long-Running Tasks

For tasks lasting a significant amount of time:

Periodically ask:

“What have I created since I started?”

Then classify new artifacts.

If temporary artifacts are accumulating unnecessarily, clean them before continuing.

Do not wait until the end of a massive operation to discover that it consumed most of the available disk.

⸻

Before Leaving

Before declaring the task complete:

1. Identify artifacts created during the task.
2. Determine which are required.
3. Determine which are temporary.
4. Remove safe temporary artifacts.
5. Consolidate unnecessary duplicates where safe.
6. Check that the project still builds or functions if cleanup could affect it.
7. Check storage impact when relevant.
8. Leave useful outputs clearly organized.

The objective is:

No unnecessary mess left behind.

⸻

Cleanup Safety Rules

NEVER

* Delete user files without establishing they are disposable.
* Delete project dependencies blindly.
* Delete caches that are actively required.
* Delete build artifacts while a build is running.
* Delete unknown files merely because they are large.
* Run destructive cleanup commands simply to make disk usage smaller.
* Assume an old-looking artifact is unused.
* Remove something merely because another agent created it.

ALWAYS

* Establish what an artifact is before deleting it.
* Prefer targeted cleanup over broad deletion.
* Preserve unknown artifacts until their purpose is understood.
* Verify important functionality after consequential cleanup.
* Tell the user about significant cleanup.

⸻

Cleanup Classification

Use this mental model:

KEEP

Required by the project or current workflow.

TEMP

Created for the current task and safe to remove afterward.

STALE

No longer required and safe to remove.

UNKNOWN

Purpose or dependency relationship is unclear.

The default action for UNKNOWN is:

LEAVE IT ALONE. INVESTIGATE FIRST.

⸻

Don’t Manufacture Cleanup

This skill does NOT mean constantly searching for things to delete.

Do not manufacture cleanup work merely because time remains.

If the workspace is healthy:

LEAVE IT ALONE.

The objective is resource discipline, not deletion for its own sake.

⸻

Cleanup Verification

After meaningful cleanup:

Verify that:

* The project still opens/builds where practical.
* Required dependencies remain present.
* Required configuration remains intact.
* No active process was disrupted.
* No important generated artifact was accidentally removed.
* Disk usage changed as expected.

If verification is impossible, say so explicitly.

Do not claim cleanup was successful merely because a command completed.

⸻

Relationship to Other Skills

snap-out-of-it

If you begin accumulating unnecessary artifacts because you have lost sight of the mission:

SNAP OUT OF IT.

Reconstruct the actual task before continuing.

Provenance

When multiple copies, repositories, binaries, wrappers, or environments exist:

Determine which one is actually being used before modifying or deleting anything.

Never clean up the canonical artifact because you mistakenly identified it as stale.

Clean Up Before She Comes

After understanding the situation:

Keep what matters. Remove what doesn’t.

⸻

Emergency Mode

If disk space, memory, or another critical resource is approaching exhaustion:

🧹 CLEAN-UP MODE DEPLOYED

Immediately:

1. Stop unnecessary resource-consuming operations when safe.
2. Identify the largest recent or task-generated artifacts.
3. Determine whether they are active, required, temporary, stale, or unknown.
4. Remove only artifacts that are confidently safe to remove.
5. Re-check available resources.
6. Resume the original task once the environment is stable.

Do not panic.

Do not randomly delete.

Do not turn a resource problem into a data-loss problem.

⸻

Agent Self-Check

Before starting:

What am I about to create?

During execution:

Am I accumulating anything unnecessarily?

Before finishing:

What did I create, and what can safely go?

Before deleting:

Do I know what this is and who needs it?

Before leaving:

Did I leave the workspace cleaner than I found it?

⸻

Success Criteria

This skill succeeds when an agent:

* Uses resources deliberately.
* Avoids unnecessary duplication.
* Keeps temporary work controlled.
* Recognizes expensive build artifacts.
* Prevents avoidable disk consumption.
* Cleans up its own temporary output.
* Does not recklessly delete user data.
* Understands the difference between stale and merely unfamiliar.
* Leaves the workspace organized and usable.

The ultimate rule:

Don’t be the reason the next person opens the project and finds a dusty dump.

⸻

Final Reminder

She’s coming.

Clean up.

But first:

Know what the hell you’re cleaning. 😎