# SwifWeb - Agent Governance

## Repository Identity

SwifWeb is a Swift package/framework for building browser applications and exposing Web-platform APIs to Swift. The SwiftPM package is named `web`; public library products are focused modules such as `WebFoundation`, `Events`, `DOM`, `CSS`, `Web`, and dedicated Web API modules. Canonical naming authority lives in `.agent/PRODUCT_IDENTITY.md`.

SwifWeb is wrapper-first and standards-aligned. Browser/Web-platform specifications are the semantic authority for browser-facing APIs. Swift ergonomics are additive and must not replace or silently redefine canonical Web behavior. SwifWeb-owned application composition in `Web` is framework behavior and must not be presented as a browser standard.

Architecture is frozen by default. Contract-changing architecture work requires explicit maintainer approval.

## Authority Hierarchy

When stable documents conflict, higher authority wins. This hierarchy is for conflict resolution, not a preload list.

1. `.agent/SYSTEM_RULES.md` - global operational and engineering invariants.
2. `.agent/WORKFLOW.md`, `.agent/DEVELOPMENT_ORCHESTRATION.md`, `.agent/PARALLEL_DEVELOPMENT.md` when linked worktrees are in scope, `.agent/ARTIFACTS_WORKFLOW.md`, and `.agent/COMMIT_RULES.md` - development, orchestration, worktree, artifact, and Git workflow.
3. `.agent/PRODUCT_IDENTITY.md`, then `.agent/ARCH_INDEX.md` and the owning `.agent/architecture/*.md` files - naming, technical architecture, concurrency, performance, and architecture-ID authority.
4. `.agent/ROADMAP.md` - maintainer-approved long-term modernization sequencing and milestone intent; it does not override architecture owners.
5. `.agent/STYLE_GUIDELINES.md`, applicable focused policies, checklists, and skills - implementation conventions inside architecture boundaries.
6. `.agent/PROJECT_MEMORY.md` and `.agent/SOURCE_MAP.md` - durable current-state and navigation facts.
7. `.agent/OPEN_DECISIONS.md` - unresolved architecture choices only.
8. `.agent/TASKS.md`, `.agent/TODO.md`, `.agent/TECH_DEBT.md`, and `.agent/TASKS_ARCHIVE.md` - active work, retained future work, verified debt, and compact history.
9. `.agent/CONTEXT_LOADING_RULES.md`, `.agent/CONTEXT_BUDGET.md`, `.agent/PUBLIC_CONTENT_IDEAS.md`, `.agent/SKILL_INDEX.md`, `.agent/REFERENCE_PROJECTS.md`, `.agent/TEMPLATE_INDEX.md`, skills, and templates - progressive routing and focused operational guidance.

`.artifacts/**` is disposable Git-ignored working memory and never stable authority.

Architecture owners win on Web semantics, module ownership, bridge behavior, and application boundaries. Link to owners instead of duplicating full contracts in routers or workflow docs.

## Mandatory Development Workflow

Use **PLAN -> IMPLEMENT -> AUDIT**.

- Non-trivial work requires current-repository research and a reviewed plan before production mutation.
- Use `.agent/DEVELOPMENT_PHASES.md` for SwifWeb-specific phase mechanics.
- For non-trivial iterative LLM-assisted work, load `.agent/DEVELOPMENT_ORCHESTRATION.md` and `.agent/ARTIFACTS_WORKFLOW.md`.
- Large or cognitively dense implementation/correction work is decomposed into numbered surgical task files; detailed mechanics live in those files and the executor receives one short coordinator prompt.
- Executor reports, builds, tests, and browser/runtime checks are evidence, never proof. Independently inspect actual source, diff, Git state, and relevant architecture owners.
- If a materially reviewed assumption fails during implementation, stop that path and re-plan instead of silently widening scope.
- Staging, commit, and push are separate explicit Git gates governed by `.agent/COMMIT_RULES.md`.

## SwifWeb Engineering Routing

For source/API work:

1. Use `.agent/ARCH_INDEX.md` to select **one primary architecture owner**.
2. Add at most two supporting architecture owners only when the task genuinely crosses their boundaries.
3. Inspect analogous current SwifWeb source before inventing a new abstraction.
4. For browser-facing APIs, confirm current primary Web-standard semantics before finalizing public behavior when those semantics are material.
5. Preserve target ownership and dependency truth from `Package.swift`.
6. Keep shared JavaScript interop policy in `WebFoundation`; API-specific calls may remain in feature targets when that is the natural owner.
7. Preserve JavaScript value/object/closure/promise/callback/event lifetime and receiver semantics explicitly.
8. Follow `architecture/CONCURRENCY.md` for Swift 6.4 strict-concurrency ownership and async/await design.
9. Follow `architecture/PERFORMANCE.md` for source-topology, dependency-cost, structural-efficiency, and `.wasm` size decisions.
10. Keep wasm/native behavior truthful and separate.

Do not introduce speculative universal abstraction layers, alternate browser models, or unrelated runtime paradigms merely for symmetry.

## Mandatory Context Budget

Normal work:

- starts here;
- uses `ARCH_INDEX.md` to select one primary architecture owner;
- keeps at most three active architecture owners by default: one primary plus at most two supporting owners;
- loads at most one operational skill by default;
- uses `SOURCE_MAP.md` only when source ownership/location is not already obvious;
- treats `PROJECT_MEMORY.md`, task/debt/history files, parallel-worktree rules, public-content docs, and `.artifacts/**` as lazy context;
- inspects the smallest relevant source subset and stops loading at decision-complete context.

Operational orchestration/artifact docs do not consume architecture-doc slots, but they are not automatic startup reads. Full rules: `.agent/CONTEXT_LOADING_RULES.md` and `.agent/CONTEXT_BUDGET.md`.

## Documentation Self-Maintenance

- Stable docs must match current implementation and reviewed architecture.
- Architecture IDs have exactly one authoritative owner; cite instead of restating alternate full rules.
- Update only docs whose owned durable fact actually changed.
- Keep transient execution history, local tool IDs, temporary logs, external research provenance, and task-specific evidence in `.artifacts/**`.
- If `.artifacts/**` disappears, reconstruct current context from stable docs + Git + actual source; never invent lost evidence.
- Stable docs must remain portable and must not depend on a sibling checkout or machine-local absolute path.

After meaningful research/design/implementation/correction/audit, perform the lazy capture check owned by `.agent/PUBLIC_CONTENT_IDEAS.md`. Open the bank only after a positive check or for explicit public-content work.

## Git Safety

Follow `.agent/COMMIT_RULES.md`.

Preserve unrelated staged, unstaged, and untracked user work. Never stage, unstage, commit, amend, reset, restore, clean, stash, rebase/merge, push, or rewrite history unless the maintainer explicitly authorizes that exact operation and scope.

`.artifacts/**` must remain ignored and must never be staged or committed.

## Task / Durable State

- `ROADMAP.md` owns maintainer-approved long-term sequencing and milestone intent.
- `TASKS.md` owns active maintainer-approved executable work.
- `TASKS_ARCHIVE.md` owns compact completed-task history worth retaining.
- `PROJECT_MEMORY.md` owns durable non-obvious current facts.
- `OPEN_DECISIONS.md` owns genuinely unresolved architecture choices.
- `TODO.md` owns retained low-priority future ideas.
- `TECH_DEBT.md` owns verified stable debt.

Do not use `.artifacts/NEW_CHAT.md` as permanent project memory. It is transient continuation context only.

## External Standards and Dependencies

Route current Web-standard, JavaScriptKit, and external-repository evidence through `.agent/REFERENCE_PROJECTS.md`. Current primary standards and actual dependency configuration outrank stale prose or remembered API behavior.
