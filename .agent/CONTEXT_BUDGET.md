# Context Budget

Token discipline is mandatory for stable SwifWeb agent behavior.

## Target Budget

- Typical task context: `3000-7000` tokens when the task can safely fit there.

## Loading Priority

1. Root routing (`AGENTS.md`).
2. Operational orchestration/artifact owners only for non-trivial iterative work.
3. `ARCH_INDEX.md` to select one primary architecture owner.
4. That primary owner, plus up to two supporting architecture docs only when needed.
5. Targeted source reads; use `SOURCE_MAP.md` only when source location/ownership is unclear.
6. One relevant skill/template only when useful.
7. Standards/dependency evidence only when current external semantics materially affect the task.
8. Parallel-worktree, task/history/debt, public-content, and artifact context only when the current task explicitly routes there.

## Budget Rules

- Authority hierarchy is conflict resolution, not a preload list.
- Keep active architecture docs <= 3 by default: one primary owner + at most two supporting owners.
- `DEVELOPMENT_ORCHESTRATION.md` and `ARTIFACTS_WORKFLOW.md` do not consume architecture-doc slots, but load them only for non-trivial iterative work.
- `PARALLEL_DEVELOPMENT.md` is cold context unless linked worktrees/parallel lanes are actually in scope.
- `PROJECT_MEMORY.md`, task/debt/history docs, public-content docs, external evidence, and `.artifacts/**` are lazy.
- Prefer section/range reads of long owners when architecture IDs already identify the relevant contract.
- Avoid full-file source reads when symbol/section-level reads are enough.
- Do not preload all skills/templates or re-read already loaded docs without a concrete reason.
- Prefer incremental context growth and stop at decision-complete context.

## Safety Override

If the budget must be exceeded for a cross-cutting architecture/governance audit or safety-critical task, load the smallest additional context required and record why in the relevant plan/audit artifact.
