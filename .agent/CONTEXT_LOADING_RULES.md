# Context Loading Rules

Mandatory progressive-loading discipline for SwifWeb agent work. The goal is decision-complete context, not complete-document awareness.

## Default Budget

For normal work:

- load **1 primary architecture owner** plus at most **2 supporting architecture docs** only when genuinely needed;
- load **at most 1 operational skill** by default;
- inspect the **smallest relevant source subset**;
- do not bulk-load `.agent/architecture/**`, `.agent/skills/**`, templates, artifacts, task/debt/history files, or external repositories.

## Loading Sequence

1. Read root `AGENTS.md`.
2. If work is non-trivial iterative LLM/coding-agent development, load `DEVELOPMENT_ORCHESTRATION.md` and `ARTIFACTS_WORKFLOW.md`; otherwise do not load them merely because they exist.
3. Load `PARALLEL_DEVELOPMENT.md` only when linked worktrees/parallel lanes are actually in scope.
4. Use `ARCH_INDEX.md` to identify the **primary** architecture owner.
5. Load that primary owner. Prefer the smallest decision-complete section/range when the relevant IDs are already known. Add up to two supporting architecture docs only when the task actually crosses their boundaries.
6. Load `STYLE_GUIDELINES.md` for Swift production/test edits. Policy docs do not replace architecture owners.
7. Use `SKILL_INDEX.md` only when a concrete operational procedure applies; load at most one skill by default. A dedicated verification step may switch skills rather than keeping several loaded.
8. Use `SOURCE_MAP.md` only when source ownership/location is not already obvious, then inspect only the exact source/test/package files required.
9. Route current Web-standard, JavaScriptKit, or external-repository research through `REFERENCE_PROJECTS.md`; inspect only the evidence required for the decision.
10. Load `ROADMAP.md` only when milestone sequencing/product direction matters. Load `PROJECT_MEMORY.md`, `TASKS.md`, `OPEN_DECISIONS.md`, `TECH_DEBT.md`, `TASKS_ARCHIVE.md`, or similar durable-state files only when the task actually needs their state/history.
11. Treat `PUBLIC_CONTENT_IDEAS.md` and `.agent/public-content-ideas/**` as lazy communication context. Load only after a positive capture check or for explicit public-content work.
12. Load `.artifacts/**` only for the **active** planning/execution/audit/handoff lineage. Do not bulk-load old research or sibling task waves.
13. Stop loading once ownership, contract, scope, and required evidence are clear. Do not re-read already loaded documents without a concrete reason.

## Task Classification

- New Web API/public wrapper shape -> `API_DESIGN_RULES.md` primary.
- Target ownership/dependency/export work -> `MODULES.md` primary.
- Web-standard naming/semantic compatibility -> `SPEC_ALIGNMENT.md` primary.
- JavaScript value/object/closure/promise/callback/wasm behavior -> `RUNTIME_BRIDGE.md` primary.
- Swift 6 isolation, Sendable, task/cancellation ownership -> `CONCURRENCY.md` primary.
- Wasm-size, source-topology, structural-efficiency, overload/generic/dependency-cost work -> `PERFORMANCE.md` primary.
- Shared interop primitive/policy -> `FOUNDATION_RULES.md` primary.
- Event work -> `EVENT_MODEL.md` primary.
- DOM work -> `DOM_MODEL.md` primary.
- CSS work -> `CSS_MODEL.md` primary.
- High-level app composition/routing -> `ARCHITECTURE.md` primary.
- Governance/control-plane migration -> `ARCH_INDEX.md` plus only affected stable owners; cross-cutting context escalation is explicit.

## Source Navigation Rule

Use `SOURCE_MAP.md` before broad discovery only when source ownership/location is unclear. Skip it when the exact target source is already known. Update it only when durable source topology/ownership changes.

## Escalation

Broader context is allowed for genuinely cross-cutting architecture/documentation migrations or audits. State why the normal budget is insufficient, load the smallest extra set, then return to focused routing afterward.

The budget is a discipline, not permission to ignore a clearly relevant owner merely to stay under a number.
