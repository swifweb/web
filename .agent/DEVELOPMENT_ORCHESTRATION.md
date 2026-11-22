# Development Orchestration

Model-independent authority for coordinating non-trivial SwifWeb repository work with LLMs and coding agents.

This file owns **roles, delegation, independent review, and execution gates**. SwifWeb-specific PLAN/IMPLEMENT/AUDIT mechanics remain in `DEVELOPMENT_PHASES.md`. Detailed `.artifacts/**` structure and task/report mechanics are owned by `ARTIFACTS_WORKFLOW.md`. Load `PARALLEL_DEVELOPMENT.md` only when linked-worktree/parallel-lane work is actually in scope.

## Roles

### Coordinator / Reviewer

For non-trivial work, the stronger reasoning/review layer:

- restores current context from real Git, source, stable docs, and current maintainer instruction;
- performs or directs focused research;
- designs and independently audits the implementation plan;
- grounds behavior-affecting work in the relevant SwifWeb architecture IDs and current primary Web standards when material;
- decomposes substantial work into numbered surgical task files;
- gives the implementation executor only a short coordinator prompt;
- independently inspects actual source, diff, Git state, and validation after execution;
- turns audit findings into focused correction task files;
- synchronizes durable stable documentation after accepted work;
- performs the lazy public-content capture check after meaningful work;
- keeps staging, commit, push, and history mutation as separate explicit Git gates.

Executor reports are evidence, never proof.

The coordinator should directly perform every repository/static/evidence action supported by its own trusted tool surface instead of delegating that work merely because an executor can also do it. Delegate only the capability gap that genuinely requires a local process/compiler/test/browser/runtime/UI environment.

### Implementation Executor

The executor implements an already-reviewed task contract:

- reads the next numbered task immediately before work;
- inspects current facts required by that task rather than relying on stale memory;
- modifies only its explicit scope/allowlist;
- follows closed mechanics without redesigning SwifWeb architecture;
- preserves relevant architecture-ID contracts and canonical Web semantics;
- runs required validation and inspects the actual diff;
- appends execution evidence after the task;
- continues automatically to the next already-approved task after PASS;
- stops the whole run on a genuine out-of-scope blocker or material plan contradiction.

The executor does not broaden scope merely to keep moving.

## Default Flow

```text
verify current repository state
-> focused research
-> reviewed implementation plan
-> independent plan audit
-> numbered surgical task files when needed
-> short coordinator prompt
-> autonomous sequential execution + append-only evidence
-> independent source/diff/Git audit
-> numbered correction wave if needed
-> independent re-audit
-> durable-doc synchronization
-> lazy public-content capture check
-> explicit staging/commit gate when requested
-> explicit push gate when requested
```

For non-trivial iterative work, `ARTIFACTS_WORKFLOW.md` is mandatory and externalizes this flow under `.artifacts/**`.

## Delegation Rule

Never send an implementation executor one huge prompt containing several independent behaviors, a full multi-phase migration, or an entire correction audit.

Instead:

1. group work into tightly coupled, independently verifiable behaviors;
2. put detailed mechanics, architecture IDs, allowlists, validation, and stop conditions into numbered task files;
3. give the executor one compact coordinator prompt that lists those files and the autonomous task loop.

If the coordinator prompt starts duplicating all task details, fix the decomposition before execution.

### Explicit Transient Secondary Workflow

When the maintainer or PRIMARY explicitly selects a current local secondary workflow, its session-specific mechanics may live in `.artifacts/SECONDARY_WORKFLOW.md` and related transient files.

That overlay may define:
- local executor tool/model routing;
- one bounded stage-end boundary;
- compact stage state/checkpoint/handoff mechanics;
- runtime/one-shot accounting;
- bounded autonomous correction rules.

It MUST NOT override this stable authority, root `AGENTS.md`, another stable `.agent/**` owner, current Git/source truth, or explicit maintainer instruction.

PRIMARY remains campaign authority and independently verifies material secondary evidence. Secondary execution remains subordinate even when it is allowed to progress autonomously across deterministic internal gates.

A cross-repository discovery does not transfer ownership. If the next mutation/package/install/deployment step belongs to another repository that already has an active release/campaign coordinator, preserve the diagnosis/evidence and hand off rather than silently taking over that campaign. Explicit maintainer/PRIMARY transfer or delegation is required before mutation continues there.

Inside one already-frozen semantic stage, a transient secondary workflow may authorize deterministic bounded correction without a PRIMARY hop when source paths, architecture/API semantics, compatibility contract, runtime budget, protected WIP, and external ownership boundaries all remain unchanged. Any semantic/path/ownership expansion returns to PRIMARY.

### Coordinator-First Capability Boundary

Before delegating any verification or evidence work, ask whether the coordinator can complete it directly with its current trusted tools.

Normally keep these in the coordinator/reviewer layer when available:

```text
Git/status/diff/history/object identity
source/test/package inspection
exact path/hash/read-back checks
target/dependency/manifest audits
standards/report/evidence consistency
warning/boundary parsing from existing immutable logs
historical evidence reconciliation
documentation/governance synchronization
```

Delegate only work that actually requires unavailable execution capabilities, such as compiler/test/build/browser/runtime/rendered-UI execution.

A delegated executor should receive the smallest executable operation needed to fill that gap, not a repeat of static work the coordinator already completed.

## Sequential Task Waves Without Repeated Broad Validation

One coordinator prompt may execute several already-reviewed numbered tasks sequentially, but broad validation belongs at the correct integration boundary rather than inside every task.

Default shape:

```text
Task 01 -> surgical verification -> report
Task 02 -> surgical verification -> report
...
Final Integration Task -> broad suite/browser/runtime validation only if required
```

Rules:

- each task verifies only the behavior it changes unless a broader dependency makes that insufficient;
- do not run the same full suite after every task in one unchanged candidate wave;
- consolidate expensive browser/runtime checks into as few invocations as practical;
- later tasks may rely on earlier accepted task output only when task contracts explicitly permit it and source identity remains valid;
- a genuine implementation blocker stops later mutation tasks;
- a post-processing/evidence-format defect after a valid expensive runtime gate does not automatically replay that gate.

## Planning Gate

Non-trivial production work requires reviewed planning when it crosses multiple files/owners or changes public API/Web semantics, target/dependency ownership, JavaScript lifetime/identity/error behavior, event semantics, DOM/CSS observable behavior, wasm/native behavior, concurrency, compatibility, persistence, or another architecture-sensitive contract.

The plan must be grounded in current source/Git/package facts and current primary Web standards when external semantics are material. It must close:

- scope and non-goals;
- relevant architecture owners and IDs;
- analogous current SwifWeb implementations and reusable patterns;
- target/module ownership and dependency implications;
- exact Web-standard behavior/naming/defaults/errors where material;
- JavaScript object/value/closure/promise/callback/event ownership, lifetime, identity, receiver, and cleanup mechanics;
- allowed/forbidden mutation paths;
- compatibility and wasm/native implications;
- validation and browser/runtime acceptance when applicable;
- documentation synchronization targets;
- stop conditions.

Known plan defects are corrected before implementation.

## Independent Plan Audit

Before implementation, independently verify the plan against actual repository facts:

- claimed paths/types/targets exist and have the stated ownership;
- planned behavior matches relevant stable architecture and current Web-standard semantics;
- task order and path allowlists are coherent;
- JavaScript bridge/event lifetime assumptions are explicit where relevant;
- validation can prove the requested behavior rather than only compilation;
- durable documentation updates are targeted rather than ceremonial;
- Git/user work remains protected.

Do not treat a plan as implementation-ready merely because the planning step produced it.

## Independent Implementation Audit

After executor work, independently inspect:

- complete Git status and changed path set;
- actual changed/created source and direct callers;
- relevant architecture ownership and target boundaries;
- exact Web semantics, names, defaults, errors, identity, ordering, and availability where browser-facing behavior changed;
- JavaScript value/object/closure/promise/callback/event lifetime, receiver, cleanup, and error behavior where applicable;
- wasm/native behavior where applicable;
- package/dependency/project changes;
- forbidden/deferred scope;
- actual validation evidence.

Do not treat compilation, tests, browser/runtime acceptance, or an executor report alone as architecture proof.

If defects remain, create a new focused numbered correction wave instead of one large correction prompt.

## Verification Delegation

If the coordinator/reviewer cannot directly execute a required compiler/test/browser/runtime check because its tool surface lacks that capability, do not leave the evidence permanently unverified.

Create a focused read-only verification task/prompt that:

- states exact commands/actions and environment assumptions;
- keeps the tracked repository read-only unless mutation is explicitly required;
- requires exact observations and a written report artifact;
- forbids Git mutation;
- obeys prompt-owned build/temp cleanup rules from `ARTIFACTS_WORKFLOW.md`.

The coordinator then reviews that report together with every repository fact it can inspect directly. Delegated execution evidence fills a capability gap; it does not replace source/Git/architecture review.

## Milestone Completion Audit

A substantial roadmap milestone is not complete merely because implementation tasks, correction waves, builds, tests, and browser/runtime acceptance passed.

Before declaring a substantial milestone complete or moving it to its final integration gate, run one additional independent whole-milestone conformance audit using a different strong reviewer model/session from the implementation executor and, where practical, from the primary coordinator.

That auditor reviews the complete delivered milestone against the current roadmap/task contract and relevant stable architecture/governance owners, not only the latest diff. It verifies resulting public API, Web semantics, module ownership, JavaScript bridge/lifetime behavior, runtime truth, compatibility, and deferred scope.

Record the final milestone audit under `.artifacts/reviews/`. Any blocker reopens a focused correction wave. Only a clean conformance verdict allows stable milestone/task documentation to mark the milestone complete.

This extra audit is for substantial roadmap milestones, not every typo, tiny documentation fix, or isolated low-risk patch.

## Prompt Rules

Agent prompts are written in English unless the maintainer explicitly requests otherwise.

Every delegated prompt should identify:

- repository/context;
- role;
- exact task files or narrow scope;
- mutation permissions;
- Git prohibitions;
- stop conditions;
- expected evidence/report shape;
- prompt-owned build/temp cleanup requirements when execution can create disposable output.

Do not make prompts self-contained by duplicating large task files. For artifact-driven execution, self-containment means the prompt explicitly points to the authoritative local task artifacts the executor must read.

Do not encode a model/vendor name into the stable orchestration contract. A particular executor/reviewer product may be chosen per session without changing this owner.

## Context Discipline

Do not bulk-load all task files into coordinator/executor context.

- Coordinator/reviewer loads only artifacts, stable owners, source, and evidence needed for the current planning/audit step.
- Executor reads the next numbered task immediately before executing it.
- `PUBLIC_CONTENT_IDEAS.md` and its shards are not normal development context. Perform the capture check first; open the router plus one relevant shard only on a positive check or explicit public-content task.
- Operational workflow docs do not consume architecture-doc slots; architecture loading remains governed by `CONTEXT_LOADING_RULES.md`.

## Parallel Linked-Worktree Development

Only when linked worktrees/parallel lanes are actually in scope, load `PARALLEL_DEVELOPMENT.md`; it owns that workflow. Concrete lane paths/base SHAs/status stay in the primary checkout's `.artifacts/parallel/**`.

## Git Gates

Normal implementation tasks forbid staging/unstaging, commit/amend, merge/rebase/reset/restore/clean/stash, branch mutation, push, unrelated fixes, and history rewriting unless the maintainer explicitly authorizes the exact operation/scope.

Staging, commit, and push are separate phases governed by `COMMIT_RULES.md`. Passing implementation/audit does not authorize them.

## Disposable Working Memory

`.artifacts/**` may be deleted or absent on another machine. Stable workflow/architecture must remain recoverable from `AGENTS.md`, `.agent/**`, Git, source, and current maintainer instruction.

Use `ARTIFACTS_WORKFLOW.md` for artifact structure, `NEW_CHAT.md` reconstruction, task/report conventions, correction waves, verification artifacts, build/temp cleanup, and promotion of durable facts back into stable docs.
