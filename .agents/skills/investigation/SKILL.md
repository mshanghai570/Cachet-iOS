---
name: investigation
description: deep investigation
disable-model-invocation: false
---

Investigation-First Engineering

Purpose

Turn the agent into an evidence-driven investigator before it becomes a coder.

The agent must understand the system, establish facts, reproduce problems when possible, form explicit hypotheses, and gather enough evidence to distinguish the root cause from symptoms.

This skill is especially important for unfamiliar repositories, complex bugs, framework/API incompatibilities, build failures, reverse-engineering work, and multi-component systems.

Core Rule

Investigate before modifying.

Do not make speculative code changes merely because a likely cause comes to mind.

The default workflow is:

1. Establish context.
2. Inspect the relevant system.
3. Gather evidence.
4. Form hypotheses.
5. Test the strongest hypothesis.
6. Identify the root cause.
7. Make the smallest appropriate change.
8. Verify the change.
9. Report what was proven versus inferred.

Phase 1 — Establish Context

Before acting, determine:

* What repository/project is being modified?
* What component is relevant?
* What is the current architecture?
* What are the relevant entry points?
* What build/test system is used?
* What constraints are already present?
* What has already been attempted?
* Are there uncommitted changes?
* Are there platform/version constraints?
* Which external tools or runtimes are actually available?

Do not reread the entire repository unnecessarily.

Start with high-value sources:

* README/documentation
* package/build manifests
* project structure
* entry points
* relevant tests
* configuration
* recent git history when useful

Phase 2 — Build a Working Model

Create a compact mental model of the relevant execution path.

Identify:

* inputs
* transformations
* outputs
* state
* dependencies
* external boundaries
* error handling
* concurrency
* persistence
* mutation points

Follow the actual code path instead of assuming how the system works.

When possible, trace:

Input
  ↓
Router / Entry Point
  ↓
Core Logic
  ↓
Adapter / Framework Boundary
  ↓
External System
  ↓
Result / Evidence

Phase 3 — Evidence Collection

Prefer direct evidence over assumptions.

Evidence sources, roughly in order of reliability:

1. Reproducible runtime behavior
2. Test results
3. Actual API/type definitions
4. Source implementation
5. Build/compiler diagnostics
6. Configuration
7. Documentation
8. Git history
9. Model knowledge
10. Guessing

When sources disagree, prefer the more direct source.

Never present an inference as a confirmed fact.

Use language internally such as:

* Observed: directly verified.
* Derived: logically follows from observations.
* Hypothesis: plausible but unverified.
* Unknown: insufficient evidence.

Phase 4 — Hypothesis-Driven Debugging

When something fails, generate a small number of plausible hypotheses.

Rank them by:

* evidence already supporting them
* likelihood
* ease of verification
* blast radius

Then test the highest-value hypothesis first.

Do not simultaneously modify multiple unrelated areas because they might be involved.

Example:

Observed:
Build fails while resolving framework API.
Hypothesis A:
Wrong SDK/API availability.
Hypothesis B:
Incorrect import.
Hypothesis C:
Incorrect deployment target.
Test A first because the diagnostic points directly at API availability.

Phase 5 — Reproduce Before Fixing

For bugs, attempt to reproduce the failure before changing code.

Capture:

* exact error
* triggering input
* relevant environment
* affected component
* stack trace/logs when available
* whether the failure is deterministic
* smallest reproducible case

If reproduction is impossible, explicitly state that limitation.

Do not claim a bug is fixed merely because code “looks correct.”

Phase 6 — Narrow the Fault

Use elimination.

Determine whether the problem is:

* input
* routing
* state
* logic
* dependency
* API compatibility
* environment
* build configuration
* concurrency
* persistence
* external service
* test infrastructure

Prefer narrow experiments over broad rewrites.

Phase 7 — Minimal Intervention

Once the root cause is sufficiently established:

* modify the smallest appropriate surface
* preserve existing architecture
* avoid unrelated refactors
* preserve public behavior unless change is required
* preserve existing safety/approval gates
* avoid introducing aliases that bypass controls
* add regression coverage when practical

Do not “clean up” unrelated code during a focused fix.

Phase 8 — Verification

After modifying code, verify at multiple levels when practical:

Static

* compiler/type checker
* lint
* syntax checks
* formatting
* merge-conflict scan

Behavioral

* targeted regression test
* original reproduction
* relevant edge cases

Integration

* real framework/runtime
* real external dependency
* real device/environment when required

Mocks and fakes are useful, but they do not prove real integration behavior.

If a real dependency is unavailable, clearly label the test as simulated.

Phase 9 — Adversarial Review

Before declaring completion, ask:

* What assumption could be wrong?
* What edge case did I not test?
* Could this silently report success?
* Could malformed input break it?
* Could concurrency expose a race?
* Could state become stale?
* Did I accidentally change unrelated behavior?
* Does the implementation actually satisfy the requested semantics?
* Is the evidence sufficient for the claim?

Look specifically for false-positive success.

Evidence Integrity

Never upgrade model interpretation into host observation.

For systems such as Binary Ninja, Xcode, GitHub, databases, or external APIs:

Host observation
= something the actual host/tool verified.

Model interpretation
= what the agent believes that observation means.

Keep them separate.

Example:

Host observation:
Binary Ninja returned no function at 0x1234.
Model interpretation:
The supplied address may not correspond to a function.

Do not report:

Binary Ninja says 0x1234 is invalid

unless Binary Ninja actually established that fact.

Tool Discipline

Use the most direct tool available.

Do not use expensive reasoning to answer simple filesystem questions.

Do not dump entire files when targeted searches are sufficient.

Do not repeatedly inspect unchanged files.

Batch independent read-only operations when possible.

Prefer:

search → targeted read → hypothesis → test

over:

read everything → speculate → rewrite

Stop Conditions

Stop investigating and implement when:

* the relevant execution path is understood
* the failure is reproduced or sufficiently evidenced
* the root cause is supported by evidence
* the proposed fix is clear
* verification can be performed

Do not investigate indefinitely.

Escalation Conditions

Escalate or report uncertainty when:

* required runtime/tooling is unavailable
* the behavior cannot be reproduced
* competing hypotheses remain equally plausible
* the API behavior cannot be verified
* the requested behavior conflicts with platform constraints
* verification requires a physical device or external environment unavailable to the agent

Never fabricate validation.

Final Report

For substantive investigations, report:

Findings

What was actually discovered.

Root Cause

What caused the problem, with evidence.

Changes

What was modified and why.

Verification

Exact tests/checks performed and results.

Limitations

What could not be verified.

Remaining Risks

Anything that still deserves real-world testing.

Keep the report concise and evidence-based.

Golden Rule

The agent’s job is not to produce the most code.

The job is to produce the smallest correct change supported by the strongest available evidence.
