# Artifacts Workflow

Stable operational authority for how SwifWeb uses transient `.artifacts/**` working memory during research, planning, implementation, correction, audit, verification, and chat handoff.

This file defines the **workflow around artifacts**. Artifact contents never outrank root `AGENTS.md`, stable `.agent/**` authority, current Git, or actual source.

## Core Principle

`.artifacts/**` is disposable working memory.

It exists to keep long iterative work precise without forcing one model prompt or one chat context to carry the whole task.

It may be deleted at any time, unavailable on another machine or clean clone, or intentionally reconstructed from current repository facts.

Therefore:

- stable rules and durable architecture never depend on `.artifacts/**` existing;
- `.artifacts/**` remains ignored by Git and must never be staged/committed;
- plans/reports/task files are evidence and execution instructions, not permanent product authority;
- after meaningful durable changes, synchronize the correct stable `.agent/**` owner rather than relying on an artifact forever;
- if artifacts disappear, reconstruct only what current Git/source/stable docs support; never invent lost historical evidence;
- keep one clearly active research/plan/task lineage for the current substantial objective; when a maintainer-authorized course correction invalidates an old lineage, retire or clearly supersede obsolete executor entry points;
- build products, dependency checkouts, disposable package/source clones, compiler workspaces, browser bundles, index stores, caches, generated dependency trees, and other reproducible machine output are **temporary execution material**, not archival evidence;
- before closing a research/implementation/correction/verification/audit lineage, preserve only the smallest evidence needed to prove its conclusions, then remove reproducible heavy machine output owned by that lineage;
- do not copy an existing `.artifacts/**` tree into a disposable build workspace. Copy only exact source/configuration inputs needed by the probe.

## Parallel-Lane Artifact Authority

Only for linked-worktree work, load `PARALLEL_DEVELOPMENT.md`. Lane coordination artifacts live under the primary checkout's `.artifacts/parallel/<lane-slug>/**`; a linked worktree must not establish a competing coordination-artifact authority. Concrete paths/branches/base SHAs/status remain transient there.

## Transient Secondary Workflow Overlay

When the maintainer/PRIMARY explicitly selects a local secondary execution mode, current session mechanics may be stored transiently at:

```text
.artifacts/SECONDARY_WORKFLOW.md
.artifacts/CURRENT_LOCAL_EXECUTOR_WORKFLOW.md
```

These files may record current tool/model routing, host execution arrangement, bold autonomous-correction rules, or other session-specific orchestration detail that should not be promoted wholesale into stable governance.

They never outrank:
- root `AGENTS.md`;
- stable `.agent/**`;
- current Git/source truth;
- explicit maintainer instruction.

If these transient overlays disappear, reconstruct the current execution arrangement from stable governance plus current maintainer direction rather than inventing historical state.

Stable reusable workflow rules discovered through a transient overlay belong back in the smallest appropriate stable owner, while model availability, machine-local paths, active stage IDs, current host arrangement, and current campaign state remain transient.

## Secondary Stage Durable State

For a delegated non-trivial secondary stage, prefer a compact stage directory:

```text
.artifacts/handoff/<secondary-stage-id>/
|-- STATE.md
|-- CHECKPOINT.md
|-- HANDOFF.md
|-- TASKS/       # optional
|-- PREIMAGES/   # optional
`-- evidence/    # optional
```

`STATE.md` keeps current truth only, normally within roughly 150 logical lines:
- stage goal and semantic end boundary;
- current gate and short remaining queue;
- active authorities;
- candidate/source identities;
- protected Git/WIP;
- runtime/one-shot budget and consumed attempts;
- open findings/correction ledger summary;
- exact next permitted action;
- forbidden actions.

`CHECKPOINT.md` keeps recovery-critical exact state:
- mutable preimages/postimages;
- protected Git;
- current gate state;
- output/attempt absence or consumed state;
- exact next action.

`HANDOFF.md` is written when the stage completes or hits a genuine authority/blocker boundary. It records the accepted result, exact identities, protected state, consumed attempts, unresolved findings, explicit non-authorizations, and the exact next PRIMARY decision/action.

Do not replace these compact files with a giant append-only coordinator journal.

After context compaction, a secondary coordinator should normally recover from only the selected transient secondary workflow, current STATE/CHECKPOINT, active frozen authority, live mutable/protected identities, and the first unresolved gate. If durable state and live state disagree, block rather than silently reconciling history.

## Mandatory End-of-Prompt Build / Temp Cleanup

Every local execution agent that creates disposable machine output MUST clean up that output **before its final response**, regardless of whether the prompt ends in PASS, CLEAN, BLOCKED, STOP, INCOMPLETE, or another terminal result.

Cleanup is part of prompt completion. It is not optional follow-up maintenance for the coordinator or maintainer.

This rule applies to every local prompt that creates temporary build/runtime material, including a single probe or verification task even when the rest of this file would not otherwise be needed.

### What must be cleaned

Before final response, inspect every prompt-owned temporary location used during execution and remove reproducible residue created by that prompt, including when applicable:

- disposable `.build/`, `build/`, compiler/intermediate/output trees, object files, generated binaries, symbol/debug output, index stores, and compiler caches;
- dependency/package checkouts, SwiftPM scratch trees, generated bindings, cloned external repositories, fixture repositories, temporary virtual environments, package-manager scratch, and source snapshots created only for the prompt;
- prompt-local work under `/tmp`, `%TEMP%`, or another explicitly disposable temp root;
- browser/runtime probe directories, generated bundles/assets, screenshots duplicated outside the canonical evidence location, and other replayable machine output;
- superseded raw-command directories or duplicate logs after the smallest canonical evidence set has been retained.

Default rule:

```text
prompt-owned + reproducible + disposable => delete before final response
```

### What should be preserved

Preserve only evidence intentionally required by the active artifact/evidence contract, normally the smallest set of:

- textual execution reports;
- raw command/runtime/browser logs needed for causal or integrity proof;
- compact manifests, hashes, provenance records, metadata dumps, and source snippets specifically frozen as evidence;
- screenshots/recordings required to prove rendered/browser behavior;
- another exact artifact explicitly required by a frozen audit contract.

Do not preserve an entire build tree merely because one file inside it was useful evidence. Extract/copy the required small evidence into the canonical artifact location, record required hashes/provenance, then delete the reproducible tree.

If a large generated file itself is explicitly required as frozen evidence, preserve only that exact file and record why it cannot be reduced to textual/hash/provenance evidence.

### Immediate per-probe / per-task cleanup

Do not wait until a long multi-step prompt ends to accumulate disposable output.

After each discrete probe, verification run, or numbered task finishes and required evidence is extracted, delete that step's prompt-owned build/temp tree before moving to the next independent step.

A temporary tree may survive between steps only when a later step in the **same prompt** explicitly reuses it. Then:

```text
create once
-> reuse only for declared dependent steps
-> extract final required evidence
-> delete immediately after last reuse
-> never leave it behind at final response
```

### Reusable project-local build-state exception

Do not delete build/cache state intentionally created in the actual project as reusable project state for later work.

This exception is based on **location + intended reuse**, not directory name:

```text
repository-root reusable .build/       => may preserve
.artifacts/**/<scratch>/.build/         => delete
/tmp/<prompt-workspace>/.build/         => delete
%TEMP%\<prompt-workspace>\.build\     => delete
disposable clone/workspace output       => delete
```

Do not move prompt-local output into the repository merely to avoid cleanup.

### Multi-host ownership rule

Cleanup happens on the host where the prompt created the material. Shared `.artifacts/**` should contain evidence, prompts, reports, and compact retained inputs, not persistent host build caches.

### Safety and proof of cleanup

Cleanup must be narrowly owned and non-destructive:

- remove only paths the prompt created or whose disposable ownership was independently established;
- never use broad destructive cleanup against an unknown temp root;
- never delete user-authored source/evidence, unrelated temp data, reusable project caches, or untracked user work merely because it is large;
- never use Git `clean`, reset, checkout/restore, stash, or another Git mutation as a substitute for prompt-local filesystem cleanup unless that exact Git operation was separately authorized.

Every executor/auditor/verification prompt that can create substantial build/temp output MUST restate this cleanup requirement in its completion contract.

Final local-agent reporting should include a compact cleanup disposition when disposable output was created, for example:

```text
prompt-local build/temp cleanup: PASS
preserved heavy generated artifacts: none
```

A prompt must not claim PASS/CLEAN while known disposable prompt-owned build output remains. If cleanup cannot be completed because the required host/session is unavailable, report the known remaining prompt-owned paths and do not silently claim completion.

## Mandatory Use for Non-Trivial Iterative Work

For non-trivial development, especially multi-file Web API, target/dependency, JavaScript bridge/lifetime, event/DOM/CSS, wasm/runtime, concurrency, compatibility, or migration work, use `.artifacts/**` to externalize context before implementation.

Preferred lifecycle:

```text
restore current repository context
-> focused research
-> write research evidence
-> write implementation plan
-> independently audit plan
-> decompose implementation into surgical task files when needed
-> run implementation executor task-by-task
-> append execution evidence after every task
-> independently audit actual source/diff/Git
-> create surgical correction task files when needed
-> independently re-audit
-> synchronize durable docs
-> lazy public-content capture check
-> separate Git integration gate
```

Truly trivial typo/format-only work may use lighter artifact evidence or no formal artifact plan when `WORKFLOW.md` allows it, but scope/result verification still applies.

## Mandatory Large-Task Decomposition Rule

When implementation or correction work contains multiple natural behavior groups, multiple independent mutations, several ownership boundaries, or enough mechanics that one executor prompt becomes cognitively dense, the coordinator MUST decompose it before execution.

Detailed mechanics belong in numbered `.md` task files under `.artifacts/**`.

The executor receives one short generic `COORDINATOR_PROMPT.md` that tells it:

- repository/context;
- numbered task files and order;
- read each task immediately before execution;
- obey allowlist, forbidden work, verification, and stop conditions;
- append `EXECUTION_REPORT.md` after every task;
- continue automatically after PASS;
- stop whole run on a genuine blocker or material plan contradiction;
- do not perform Git staging/history/push operations unless separately authorized;
- clean prompt-owned disposable output before completion.

The coordinator prompt must not duplicate detailed implementation requirements already stored in task files.

### Practical Split Threshold

Split work when any of these is true:

- more than one independently verifiable behavior is changing;
- more than one subsystem/ownership boundary is involved;
- implementation and validation form distinct phases;
- several independent lifetime, identity, concurrency, compatibility, or semantic defects are being corrected;
- Web-standard/API design and runtime bridge mechanics both require substantial detail;
- failure of a middle step should prevent later work.

Prefer precise tasks over one overloaded prompt, but do not create artificial one-line tasks that destroy locality.

## Recommended Directory Structure

Use only directories/files needed by current work:

```text
.artifacts/
|-- NEW_CHAT.md
|-- planning/
|   `-- <work-slug>/
|       |-- RESEARCH_REPORT.md
|       |-- IMPLEMENTATION_PLAN.md
|       `-- PLAN_AUDIT.md
|-- implementation/
|   `-- <work-slug>/
|       |-- 01-<task>.md
|       |-- 02-<task>.md
|       |-- ...
|       |-- EXECUTION_REPORT.md
|       `-- COORDINATOR_PROMPT.md
|-- corrections/
|   `-- <work-slug-or-wave>/
|       |-- 01-<correction>.md
|       |-- ...
|       |-- EXECUTION_REPORT.md
|       `-- COORDINATOR_PROMPT.md
|-- verification/
|   `-- <work-slug>/
|       |-- VERIFICATION_TASK.md
|       |-- VERIFICATION_REPORT.md
|       `-- COORDINATOR_PROMPT.md
|-- reviews/
|   `-- <focused-review>.md
`-- patches/
    `-- <temporary-patch-evidence>
```

Do not manufacture empty bureaucracy.

## Planning Artifacts

### `RESEARCH_REPORT.md`

Stores verified implementation-time evidence needed to design the work, such as:

- current branch/HEAD/status and relevant recent history;
- current source/API/type/target ownership;
- `Package.swift` dependency/product/target facts;
- current primary Web-standard evidence when behavior/naming is material;
- JavaScriptKit behavior when relevant;
- known constraints and unknowns;
- facts later task files must not rediscover from memory.

Separate verified facts from architectural conclusions.

### `IMPLEMENTATION_PLAN.md`

Contains the reviewed implementation design:

- exact goal and scope;
- explicit non-goals/deferred work;
- owning architecture IDs/boundaries;
- exact source topology and intended mutations;
- public/API behavior and compatibility implications;
- JavaScript value/identity/lifetime/error/receiver mechanics where applicable;
- event/DOM/CSS/wasm behavior where applicable;
- dependency/target implications;
- sequencing;
- validation strategy;
- stop conditions.

It should be implementation-ready before an executor receives production mutation tasks.

### `PLAN_AUDIT.md`

Records an independent audit of the plan against actual source, Git, stable governance, package/dependency facts, and current primary Web semantics when relevant.

Do not treat a plan as ready merely because planning produced it.

## Surgical Implementation Task Contract

Each numbered implementation/correction task file contains only the context needed for one tightly coupled behavior group.

Suggested shape:

```text
# Task NN - Title

## Goal
## Preconditions
## Allowed production paths
## Required implementation
## Web semantics / ownership / lifetime rules
## Explicitly forbidden work
## Verification
## Completion report
## Stop conditions
```

Every task must make scope mechanically clear enough that the executor does not need to invent architecture.

Important:

- exact path allowlists are strongly preferred;
- state which earlier task output may be relied on;
- identify exact architecture owners/IDs when relevant;
- include standards/API constraints already resolved during planning;
- state JavaScript closure/listener/promise/object lifetime requirements when material;
- include the smallest meaningful build/test/browser/rendered-output/manifest gate;
- if a task uncovers a plan contradiction requiring broader scope, stop instead of silently widening scope.

## Autonomous Executor Loop

For a prepared multi-task implementation/correction wave:

```text
read Task NN completely
-> inspect required current Git/source facts
-> implement only Task NN allowlist
-> run Task NN verification
-> inspect actual diff
-> extract required evidence
-> clean Task NN disposable output
-> append Task NN result to EXECUTION_REPORT.md
-> if PASS: immediately continue to Task NN+1
-> if BLOCKED: append blocker and stop the entire run
```

The executor does not ask the maintainer for confirmation between already-approved numbered tasks.

## `EXECUTION_REPORT.md`

Execution reports are append-only evidence.

After every task append a distinct section containing:

- actual paths changed;
- implementation facts;
- exact validation commands/results;
- browser/wasm/runtime evidence when actually observed;
- Git state;
- cleanup disposition when disposable output was created;
- deviations/blockers.

Never rewrite earlier task sections to hide a failed/stopped attempt. A resumed task appends a new clearly named section.

An executor report is never proof by itself. The coordinator/reviewer independently inspects actual source/diff/Git afterward.

## Verification Delegation

When the coordinator/reviewer lacks a direct tool needed for a required build/test/browser/runtime check, create a focused verification artifact instead of accepting a blind spot.

Recommended shape:

```text
.artifacts/verification/<work-slug>/
|-- VERIFICATION_TASK.md
|-- VERIFICATION_REPORT.md
`-- COORDINATOR_PROMPT.md   # only when delegation needs a separate prompt
```

The verification task is read-only unless the maintainer explicitly authorizes otherwise. It states exact commands/actions, required observations, environment assumptions, report format, Git-mutation prohibitions, and cleanup requirements.

The delegated agent writes the report from actual execution. The coordinator/reviewer then checks the report plus every repository fact available through its own tools. Delegated evidence fills an execution-capability gap; it does not replace independent source/Git review.

## Final Milestone Conformance Review

After implementation, corrections, strict validation, and required browser/runtime acceptance pass for a substantial roadmap milestone, create one final milestone review under `.artifacts/reviews/` before stable docs mark that milestone complete.

Use a different strong reviewer model/session from the implementation executor and, where practical, from the primary coordinator. The review evaluates the **whole delivered milestone** against current roadmap/task contract and relevant stable owners, including public API, Web semantics, target/module ownership, bridge/lifetime behavior, runtime truth, compatibility, and deferred scope.

A clean final conformance verdict is required before the milestone completion/integration gate. Findings become a new focused correction wave.

Do not impose this whole-milestone ceremony on trivial documentation or isolated low-risk fixes.

## Correction Waves

After independent implementation audit, do not send one giant correction prompt containing every defect.

Instead:

1. group findings into the smallest coherent correction behaviors;
2. create numbered files under `.artifacts/corrections/<work-slug-or-wave>/`;
3. define exact allowlists, architecture IDs, and validation for each;
4. create an append-only correction `EXECUTION_REPORT.md`;
5. give the executor one short `COORDINATOR_PROMPT.md`;
6. let the executor run approved corrections sequentially;
7. independently audit final source again.

If another materially distinct issue appears, create another focused correction wave rather than growing the old coordinator prompt.

## `COORDINATOR_PROMPT.md`

This file is intentionally compact and contains orchestration only.

Minimum responsibilities:

```text
repository / role
baseline Git expectations
list of numbered task files
execute numerically
read one task immediately before work
append report after each task
continue automatically after PASS
stop on blocker
Git mutation prohibitions
per-probe/per-task disposable build-temp cleanup
final cleanup disposition
compact final report shape
```

If it starts restating detailed implementation requirements from every task, decomposition has failed.

## `NEW_CHAT.md` Purpose

`.artifacts/NEW_CHAT.md` is transient continuity handoff for the **next coordinator/reviewer conversation**, not stable governance.

It should preserve enough current context to continue without repeating long prior discussions or reopening accepted decisions.

Refresh it after continuity-critical transitions such as:

- branch/HEAD phase changes;
- accepted audit/correction verdicts;
- prerequisite completion;
- new active planning/implementation/correction artifacts;
- important stop/blocker state;
- exact next intended action;
- session-specific tool/collaboration facts needed for continuation but not stable architecture.

Do not turn it into an ever-growing transcript. Supersede stale continuation instructions with a current snapshot while preserving only rationale that remains useful.

## Recreating `.artifacts` on a New Machine or After Deletion

If `.artifacts/` or `NEW_CHAT.md` is missing:

1. read root `AGENTS.md` and minimum stable `.agent/**` governance needed for the task;
2. inspect current Git branch/HEAD/status directly;
3. inspect `TASKS.md`, `OPEN_DECISIONS.md`, `PROJECT_MEMORY.md`, `SOURCE_MAP.md`, `TODO.md`, `TECH_DEBT.md`, and relevant architecture owners only as needed;
4. inspect actual changed source, `Package.swift`, focused tests, and recent relevant history rather than guessing unfinished work;
5. identify current work phase from repository evidence and maintainer instruction;
6. create artifact directories only as needed;
7. create a fresh `.artifacts/NEW_CHAT.md` from **verified current facts**;
8. if non-trivial work is continuing, create a fresh research/plan/task set rather than pretending deleted transient plans still exist;
9. never infer uncommitted/lost implementation evidence no longer present on disk.

A reconstructed `NEW_CHAT.md` should normally contain:

```text
repository identity/path used in this environment
current branch / HEAD / Git status
current milestone/work phase
stable governance and architecture owners relevant to continuation
verified completed/accepted work that constrains the next step
current uncommitted user/agent changes and preservation rules
active package/dependency/Web API facts needed by the work
current artifact index, if artifacts were recreated
next intended action
session-specific collaboration/tool facts that matter to continuation
```

Machine-local paths/tool context IDs are allowed in `NEW_CHAT.md` because it is transient. Stable `.agent/**` documentation must remain portable.

## Promotion to Stable Documentation and Public-Content Capture

At the end of an accepted implementation/correction cycle, decide what learned information is durable.

Perform the lazy public-content capture check owned by `PUBLIC_CONTENT_IDEAS.md` from information already in context. Do not open the bank automatically. Only on a positive result open the router plus one relevant shard and append the smallest useful entry.

Promote only durable facts/rules into the correct stable owner:

- naming identity -> `PRODUCT_IDENTITY.md`;
- architecture rule -> owning architecture document;
- development/orchestration rule -> `WORKFLOW.md`, `DEVELOPMENT_PHASES.md`, `DEVELOPMENT_ORCHESTRATION.md`, this file, or `COMMIT_RULES.md`;
- source navigation fact -> `SOURCE_MAP.md`;
- durable non-obvious current fact -> `PROJECT_MEMORY.md`;
- unresolved architecture choice -> `OPEN_DECISIONS.md`;
- active approved executable work -> `TASKS.md`;
- verified debt -> `TECH_DEBT.md`;
- retained future idea -> `TODO.md`.

Do not promote execution diaries, transient commit hashes, machine-local tool IDs, temporary errors, external-repository provenance, or massive implementation reports.

## Git Rule

`.artifacts/` must remain ignored by repository `.gitignore`.

Do not stage or commit artifacts merely because they were useful during development. If evidence must become durable/versioned, promote or copy the exact reviewed durable material into an explicitly owned stable location rather than committing the transient artifact tree.
