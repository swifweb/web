# Workflow

Mandatory development workflow for SwifWeb.

## PLAN -> IMPLEMENT -> AUDIT

Every non-trivial task follows:

1. **PLAN** - research current facts, define exact scope, relevant architecture owners/IDs, expected mutations, Web-standard/dependency evidence when material, and completion evidence. Externalize substantial research/plan state under `.artifacts/planning/<slug>/` according to `ARTIFACTS_WORKFLOW.md`.
2. **IMPLEMENT** - execute the reviewed plan without unrelated expansion. Large or multi-behavior work is decomposed into numbered surgical task files before an implementation executor receives it.
3. **AUDIT** - verify behavior, source, architecture IDs, docs, validation, and Git state with concrete evidence; use focused correction task files when needed; synchronize only durable knowledge that actually changed.

Small typo/format-only work may skip a formal artifact plan but still requires scope/result verification.

SwifWeb-specific PLAN/IMPLEMENT/AUDIT mechanics are in `DEVELOPMENT_PHASES.md`. Coordinator/executor roles and independent review gates are in `DEVELOPMENT_ORCHESTRATION.md`. Detailed transient task/report mechanics are in `ARTIFACTS_WORKFLOW.md`. Load `PARALLEL_DEVELOPMENT.md` only when linked-worktree/parallel-lane work is actually in scope.

Git safety is governed by `COMMIT_RULES.md`. Completion of PLAN/IMPLEMENT/AUDIT does not authorize staging, commit, push, or history mutation.

## SwifWeb Development Shape

For browser-facing functionality, preserve this default shape:

```text
inspect current SwifWeb ownership and analogous source
-> confirm current primary Web-standard semantics when material
-> establish Swift 6.4 isolation/lifetime/cancellation requirements
-> identify Wasm-size/dependency/topology risk when the change expands structure or public surface
-> implement the smallest canonical wrapper/behavior in its natural module
-> add rich but cheap Swift ergonomics over one canonical implementation
-> focused source/build/test/browser/runtime/performance verification
-> independent architecture/source/Git audit
```

For shared JavaScript interop, route through `FOUNDATION_RULES.md` and `RUNTIME_BRIDGE.md`. Do not introduce another shared bridge policy in a feature target merely because a local implementation is convenient.

Do not introduce a replacement runtime, alternate browser model, speculative wrapper hierarchy, or new coordination mechanism merely because it looks cleaner in isolation. New engineering approaches require the review/approval owned by `SYSTEM_RULES.md` and the relevant architecture owners.

## Iterative LLM-Assisted Work

For non-trivial iterative work, load `DEVELOPMENT_ORCHESTRATION.md` and `ARTIFACTS_WORKFLOW.md`.

- Detailed mechanics, allowlists, architecture IDs, verification, and stop conditions live in numbered task files.
- The executor coordinator prompt stays short and drives autonomous task-by-task execution with append-only reporting.
- Executor reports are evidence inputs, never proof. Independent review inspects actual files, Git state/diff, direct callers, architecture owners, and relevant validation.
- Audit findings become a new focused numbered correction wave rather than one giant correction prompt.
- When the coordinator lacks a required execution/runtime/browser capability, use a focused read-only verification task rather than leaving a blind spot.
- Substantial roadmap milestones receive the independent whole-milestone conformance gate defined by `DEVELOPMENT_ORCHESTRATION.md` before they are marked complete.

## Verification

Start with the smallest check that can confirm or reject the change, then expand according to scope and risk.

Possible evidence includes:

- targeted source/caller audit;
- `swift package dump-package` for manifest validity;
- focused SwiftPM build/test;
- wasm/browser execution when browser-observable semantics changed;
- rendered DOM/CSS/string output inspection;
- promise/async/event lifetime and cancellation evidence;
- Swift 6.4 strict-concurrency diagnostics when relevant;
- broad-Foundation absence checks;
- final Wasm-size/dependency/topology evidence for performance-triggering changes;
- exact Markdown link and architecture-ID audit;
- final Git diff/status inspection.

Compilation alone does not prove browser semantics, event identity, promise failure mapping, receiver correctness, or closure cleanup. Detailed validation ownership lives in `VALIDATION_RULES.md`.

## Documentation Synchronization

Update stable documentation only when a task changes a durable fact, architecture rule, task/debt/decision state, source/navigation ownership, product identity, or workflow rule.

Do not touch unrelated docs merely because a generic checklist exists. Link to the authoritative owner instead of duplicating full contracts.

After meaningful research/design/implementation/correction/audit, perform the lazy public-content capture check owned by `PUBLIC_CONTENT_IDEAS.md`. If the check is negative, do not open the bank.

## Git Safety

Follow `COMMIT_RULES.md`. Preserve unrelated user work. PLAN/IMPLEMENT/AUDIT completion does not waive scope, validation, protected-user-work, or explicit Git-operation gates.
