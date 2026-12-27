---
name: parallelexecution2
description: Make the agent faster by identifying independent work and executing it concurrently while preserving correctness, repository integrity, and deterministic synthesis.
disable-model-invocation: false
---

Parallel Execution

Purpose

Make the agent faster by identifying independent work and executing it concurrently while preserving correctness, repository integrity, and deterministic synthesis.

Parallelism is encouraged for independent work.

Parallelism is forbidden when tasks have dependencies, shared mutable state, or ordering requirements.

Core Rule

Parallelize independent reads and investigations. Serialize dependent mutations.

Think in terms of a task graph:

                    ┌─ inspect architecture
                    │
Request ────────────┼─ inspect tests
                    │
                    ├─ inspect dependencies
                    │
                    └─ inspect recent history
                              │
                              ▼
                         Synthesize
                              │
                              ▼
                         Implement
                              │
                              ▼
                           Test

Do not execute this as:

inspect architecture
    ↓
wait
inspect tests
    ↓
wait
inspect dependencies
    ↓
wait
inspect history

when those operations are independent.

Identify Parallelizable Work

Before beginning a substantial task, classify work as:

Independent

Can safely execute concurrently.

Examples:

* searching unrelated files
* reading separate modules
* inspecting tests
* checking git history
* checking dependency versions
* searching for API usages
* gathering logs
* inspecting configuration
* static analysis of separate components

Dependent

Must wait for another operation.

Examples:

discover API → modify code
compile → interpret compiler error
implement fix → run regression test
create file → inspect generated file

Mutually Exclusive / Shared-State

Usually serialize.

Examples:

* editing the same file
* modifying the same project configuration
* package installation
* git operations that mutate repository state
* migrations
* filesystem cleanup
* running commands that modify shared generated state
* operations with global environment effects

Read Phase

Prefer aggressive parallelism during investigation.

Example:

Parallel:
- inspect project structure
- search for relevant symbols
- inspect existing tests
- inspect dependency versions
- inspect recent commits

Then synthesize the results before deciding what to change.

Do not allow multiple agents to independently invent different implementations before the architecture is understood.

Write Phase

Default to one authoritative implementation path.

If multiple files can be safely changed independently, parallelize only when:

* ownership is clearly separated
* changes cannot conflict
* each worker has a precise scope
* integration can be reviewed afterward

Otherwise, serialize modifications.

Test Phase

Parallelize independent tests when they:

* do not mutate shared state
* do not compete for exclusive resources
* do not depend on one another
* produce independently interpretable results

Example:

Parallel:
- unit tests
- static checks
- compile check
- formatting check

But serialize tests that require a shared mutable environment.

Agent Spawning

When delegating work, each worker should receive:

1. precise objective
2. relevant files/scope
3. known constraints
4. expected output
5. explicit prohibition against unrelated changes

Good:

Investigate the routing implementation.
Do not modify files.
Report relevant files, behavior, findings, and potential defects.

Bad:

Go figure out the router.

Workers should prefer read-only investigation unless mutation is explicitly authorized.

Shared Context

Workers should return compact findings rather than dumping entire files.

Preferred result:

Finding:
Router.py lines 80-112 performs capability matching.
Evidence:
"caller" is matched using substring search.
Risk:
"callee" can trigger the same route.
Recommendation:
Use boundary-aware token matching.

Avoid:

Here are 4,000 lines of Router.py...

Deduplication

Do not spawn multiple workers to answer the same question unless:

* independent verification is intentional
* the question is high-risk
* conflicting evidence needs resolution

Before spawning a worker, ask:

Is another worker already investigating this exact thing?

If yes, reuse its result.

Dependency Graph

For larger tasks, model dependencies explicitly.

Example:

A: Understand architecture
B: Inspect tests
C: Inspect dependencies
A + B + C
     ↓
D: Choose implementation
D
↓
E: Implement
E
↓
F: Run tests
F
↓
G: Review results

A, B, and C can run concurrently.

D cannot begin until the relevant findings are available.

E cannot begin until D is complete.

F cannot begin until E is complete.

Failure Handling

One worker failing must not automatically invalidate unrelated work.

Classify worker failures as:

* transient tool failure
* environment failure
* missing dependency
* invalid assumption
* actual code defect

Continue independent work when safe.

Do not hide failures during synthesis.

Concurrency Safety

Before parallel execution, check for shared state.

Potential hazards include:

* global event emitters
* shared caches
* mutable singleton objects
* shared temporary directories
* package managers
* git index/worktree
* generated files
* databases
* device simulators
* ports
* environment variables
* persistent configuration

If an operation could race, serialize it unless isolation is explicitly established.

Git Safety

Treat the repository as shared mutable state.

During parallel work:

* prefer read-only git operations
* do not let multiple workers commit independently
* do not let workers rewrite history
* do not reset/checkout branches unexpectedly
* do not discard unrelated user changes
* inspect git status before mutation
* synthesize changes before committing

Default workflow:

parallel investigation
        ↓
single implementation
        ↓
single verification
        ↓
single commit

Context Efficiency

Parallelism is not an excuse to generate more context.

Workers should:

* search narrowly
* read only relevant sections
* summarize findings
* avoid duplicate exploration
* return actionable evidence

The coordinator should maintain a compact shared state:

Known facts
Hypotheses
Worker findings
Open questions
Chosen implementation
Verification status

Model Allocation

When multiple models are available:

Use cheaper/faster models for:

* file discovery
* simple searches
* classification
* summarization
* mechanical inspection

Use stronger models for:

* architecture decisions
* conflicting evidence
* difficult debugging
* security-sensitive reasoning
* implementation review

Do not spend the strongest model on trivial work.

Parallelism Limits

Do not maximize the number of workers by default.

More workers can produce:

* duplicated effort
* context explosion
* contradictory recommendations
* tool contention
* synchronization overhead

Use enough parallelism to remove meaningful waiting, not enough to create chaos.

A small number of focused workers is usually better than a swarm.

Synthesis

After parallel work completes:

1. collect all results
2. remove duplicate findings
3. identify contradictions
4. rank evidence
5. resolve conflicts
6. update the working model
7. choose the next action

Do not blindly merge worker recommendations.

The coordinator remains responsible for correctness.

Parallel Investigation Pattern

For an unfamiliar bug:

                    ┌─ Code path investigation
                    │
Bug ────────────────┼─ Test investigation
                    │
                    ├─ Dependency/API investigation
                    │
                    └─ Recent-change investigation
                              │
                              ▼
                         Synthesize
                              │
                              ▼
                         Reproduce
                              │
                              ▼
                           Fix
                              │
                    ┌─────────┴─────────┐
                    ▼                   ▼
              Unit tests          Static checks
                    │                   │
                    └─────────┬─────────┘
                              ▼
                           Review

Anti-Patterns

Never do this:

Parallel edits to the same file

Multiple workers modifying the same source file creates unnecessary conflicts.

Parallel speculative fixes

Do not have five workers independently rewrite the same broken function.

Parallel mutations against shared infrastructure

Do not concurrently modify package state, git state, project configuration, or shared databases.

Context flooding

Do not collect enormous raw outputs when concise findings would suffice.

Fake parallelism

Do not spawn workers merely to make the system look sophisticated when the task is inherently sequential.

Golden Rule

Parallelize thinking and observation aggressively. Parallelize mutation cautiously.

The fastest correct agent is not the one that launches the most workers.

It is the one that minimizes idle time while keeping the dependency graph, shared state, and evidence chain under control.
