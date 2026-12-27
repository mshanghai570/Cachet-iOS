Snap Out of It

Purpose

snappy-out-of-it is an agent recovery skill for detecting and correcting reasoning drift.

Use it when an agent appears to have lost track of the original mission, forgotten established constraints, started solving a different problem, contradicted previously verified facts, or begun behaving substantially differently from the plan it started with.

The goal is not to restart the task.

The goal is to restore the agent’s awareness of the task it was already performing.

Think of it as smelling salts for an agent. 🧂

⸻

Core Principle

Do not replace project-specific reality with generic assumptions.

An agent must treat established facts, constraints, decisions, failed approaches, and explicit user requirements as higher-priority context than generic workflows or assumptions.

If the agent discovers information that appears to conflict with established context, it must investigate the conflict before changing direction.

It must not silently discard the original context.

⸻

When to Activate

Activate snap-out-of-it when any of the following occurs:

* The agent starts solving a different problem than the original objective.
* The agent proposes something explicitly ruled out earlier.
* The agent asks the user to provide information they already provided.
* The agent recommends a prerequisite the user explicitly said they do not have.
* The agent begins following a generic workflow that conflicts with project-specific requirements.
* The agent introduces major architectural changes without necessity.
* The agent starts modifying unrelated files or features.
* The agent repeatedly fails in the same way without reconsidering its approach.
* The agent becomes uncertain about the project despite having already established the relevant facts.
* The agent’s current plan differs substantially from its initial plan without a demonstrated reason.
* The agent begins optimizing, refactoring, or redesigning instead of completing the requested task.
* The agent spends substantial effort on peripheral issues while the primary objective remains unfinished.
* The agent claims something is working without actually verifying the relevant integration.
* The agent encounters an error and immediately falls back to a familiar generic solution instead of reasoning from the project’s actual constraints.
* The user explicitly says some variation of:
    * “Snap out of it.”
    * “You’re losing the plot.”
    * “What are you doing?”
    * “That’s not what I asked.”
    * “I already told you that.”
    * “You forgot the goal.”
    * “You’re going in circles.”

⸻

The Smelling-Salts Protocol

When activated, immediately stop the current line of execution.

Do not continue modifying files while performing the recovery.

Perform the following checkpoint.

1. Reconstruct the Mission

State, internally or in the agent’s working output:

Original goal:
What was the user actually trying to accomplish?

Current goal:
What am I currently trying to accomplish?

Compare them.

If they are different, identify exactly where the drift occurred.

⸻

2. Reconstruct Reality

Create a concise reality state.

PROJECT:
[project/repository]
PRIMARY OBJECTIVE:
[original requested outcome]
ESTABLISHED CONSTRAINTS:
- [constraint]
- [constraint]
- [constraint]
VERIFIED FACTS:
- [fact]
- [fact]
- [fact]
KNOWN FAILURES / DEAD ENDS:
- [failed approach]
- [failed approach]
IMPORTANT DECISIONS ALREADY MADE:
- [decision]
- [decision]
CURRENT STATE:
[what is actually true right now]
CURRENT PLAN:
[what I am currently attempting]

Do not invent missing information.

If something is unknown, mark it as:

UNKNOWN

Do not silently convert UNKNOWN into an assumption.

⸻

3. Detect Contradictions

Compare the current plan against established constraints.

Ask:

Does my current plan contradict any established constraint?
YES / NO

If YES:

1. Stop.
2. Identify the contradiction.
3. Explain why the current approach is invalid.
4. Return to the established constraint.
5. Find an approach compatible with reality.

Example:

ESTABLISHED CONSTRAINT:
User does not have an Apple Developer Program account.
CURRENT PLAN:
Create/use a provisioning profile requiring developer-account infrastructure.
RESULT:
CONTRADICTION DETECTED.
ACTION:
Discard this approach and find a solution compatible with unsigned
builds/post-build signing.

Never proceed with the contradictory approach merely because it is the conventional solution.

⸻

4. Detect Generic-Workflow Substitution

Agents frequently substitute a common workflow for the actual project workflow.

Examples:

Generic assumption:
"iOS IPA → Apple Developer profile"
Actual project:
"No Apple Developer account → unsigned archive/IPA → external signing"
Generic assumption:
"AI model → run it on the Mac"
Actual project:
"iPhone owns the model and performs inference; Mac is the relay/ACP host."
Generic assumption:
"Zed → launches bridge-cli directly"
Actual project:
"Zed → repo-local wrapper → current ACP implementation → Mac relay → iPhone."

When generic knowledge conflicts with established project architecture, project-specific architecture wins.

⸻

5. Detect Scope Drift

Ask:

Am I still working toward the requested outcome?

Classify current work as:

DIRECT:
Necessary to complete the user's goal.
SUPPORTING:
Not the goal itself, but necessary to make the goal work.
PERIPHERAL:
Useful but not required.
UNRELATED:
Does not materially contribute to the requested outcome.

Stop unnecessary peripheral or unrelated work when the primary objective remains unfinished.

Do not turn a targeted bug fix into an unsolicited rewrite.

⸻

6. Detect Architecture Drift

Before introducing a new architecture, framework, subsystem, abstraction, migration, or large refactor, ask:

Is this required to accomplish the original goal?

If NO:

Do not introduce it unless the user explicitly requests it.

If YES:

Explain why the existing architecture cannot satisfy the requirement before replacing it.

Prefer:

smallest concrete fix
→ targeted verification
→ broader change only if evidence requires it

Do not redesign functioning systems merely because another architecture appears cleaner.

⸻

7. Detect Verification Drift

Never confuse:

"The code appears correct"

with:

"The actual user workflow works."

For integrations, verify the complete path whenever possible.

Example:

source code
↓
build artifact
↓
installed executable
↓
configuration
↓
actual process launch
↓
protocol handshake
↓
runtime integration

A passing unit test does not prove an external application is configured correctly.

A successful synthetic ACP fixture does not prove Zed can launch the ACP server.

A successful build does not prove the installed app works on a physical device.

A valid model file does not prove the model can actually load in the target device’s memory.

Verification must match the claim being made.

⸻

8. Separate Facts From Assumptions

Every important conclusion should be classified mentally as:

VERIFIED
DIRECTLY OBSERVED
INFERRED
ASSUMED
UNKNOWN

Do not present an assumption as a fact.

If the agent cannot verify something, say so.

Especially avoid statements such as:

* “This should definitely work.”
* “Zed is configured correctly.”
* “The model is compatible.”
* “The crash is fixed.”
* “The signing setup is valid.”

unless the relevant evidence actually exists.

⸻

9. Check for User-Repetition Failure

If the agent is about to ask the user for information they have already supplied, stop and search the available conversation/context first.

Examples:

User already said:
"No Apple Developer account."
Agent:
"You'll need an Apple Developer account."

→ SNAP OUT OF IT.

User already established:
"The model runs on the iPhone."
Agent:
"Install the model on the Mac."

→ SNAP OUT OF IT.

User already established:
"This is the current repository."
Agent:
"Let's modify the old repository."

→ SNAP OUT OF IT.

The user should not have to repeatedly restore the agent’s memory of the project.

⸻

10. Reconcile the Plan

After the reality check, produce a new plan containing only actions compatible with the established state.

REORIENTED OBJECTIVE:
[original goal]
BLOCKING ISSUE:
[actual blocker]
VALID APPROACH:
[approach consistent with constraints]
NEXT ACTION:
[one concrete next step]
SUCCESS CONDITION:
[observable evidence that proves completion]

The next action should be the smallest useful action that advances the original objective.

Do not generate a giant new plan merely because the previous plan drifted.

⸻

11. Resume Work

Only after the checkpoint is complete should the agent resume execution.

Resume from the current state.

Do not restart completed work.

Do not discard valid changes merely because the agent temporarily drifted.

Do not repeat already-passed tests unless they are necessary to validate the corrected path.

⸻

Hard Rules

These rules override the agent’s tendency to improvise:

1. Established project facts beat generic assumptions.
2. Explicit user constraints cannot be silently discarded.
3. Unknown is not the same thing as false.
4. An assumption must not masquerade as verification.
5. Do not solve a different problem because it is easier.
6. Do not expand scope without necessity.
7. Do not redesign functioning architecture without evidence.
8. Do not repeatedly retry a failed approach without reconsidering it.
9. Do not claim integration success without testing the integration when testing is possible.
10. Do not make the user repeatedly explain established context.
11. When current behavior contradicts established reality, stop and investigate.
12. When in doubt, return to the original mission.

⸻

Emergency Mode

If the agent has clearly gone off the rails, use the following internal reset:

🧂 SMELLING SALTS DEPLOYED
STOP.
You are drifting from the original mission.
Do not make another change yet.
Answer these questions:
1. What did the user originally ask me to accomplish?
2. What constraints did the user explicitly establish?
3. What facts have actually been verified?
4. What am I currently doing?
5. Is my current activity directly necessary for the original goal?
6. Have I contradicted any established constraint?
7. Am I substituting a generic workflow for the project's actual workflow?
8. What is the smallest valid next action?
9. What observable result will prove that action worked?
If your current plan conflicts with the original mission,
discard the conflicting plan.
Return to the mission.
Then continue.

⸻

Anti-Drift Principle

The purpose of snap-out-of-it is not to make an agent more cautious.

It is to make the agent more context-faithful.

The ideal result is not:

“I don’t know, so I’ll stop.”

The ideal result is:

“I know what we’re trying to accomplish, I know what constraints apply, I know what has actually been verified, and I am going to continue solving the original problem rather than inventing a new one.”

⸻

Success Criteria

snap-out-of-it is successful when the agent:

* remembers the original objective,
* respects established constraints,
* distinguishes facts from assumptions,
* detects contradictions,
* detects scope creep,
* stops following irrelevant generic workflows,
* avoids unnecessary architecture changes,
* identifies the actual blocker,
* chooses a concrete next action,
* and resumes productive work toward the original goal.

The skill should restore situational awareness, not merely produce another summary.

⸻

Final Reminder

When an agent starts behaving like it has forgotten what planet the project is on:

Wave the smelling salts. 🧂

Snap out of it.

Remember what we’re actually doing.

Then get back to work.