# Architecture Index

Authoritative routing and architecture-ID ownership index for SwifWeb. Keep context minimal and task-focused. This file is a router: load only the owner needed for the current task.

Operational development authorities are routed separately from technical architecture:

- canonical project/package/module naming: `PRODUCT_IDENTITY.md`;
- long-term modernization sequencing: `ROADMAP.md`;
- workflow: `WORKFLOW.md`;
- SwifWeb-specific PLAN/IMPLEMENT/AUDIT mechanics: `DEVELOPMENT_PHASES.md`;
- coordinator/executor roles and independent review gates: `DEVELOPMENT_ORCHESTRATION.md`;
- linked-worktree/parallel-lane hierarchy: `PARALLEL_DEVELOPMENT.md`;
- transient research/plan/task/report/handoff mechanics: `ARTIFACTS_WORKFLOW.md`;
- Git/staging/commit safety: `COMMIT_RULES.md`;
- progressive loading/token budget: `CONTEXT_LOADING_RULES.md` and `CONTEXT_BUDGET.md`;
- validation: `VALIDATION_RULES.md`;
- formal patch review: `PATCH_REVIEW_RULES.md`;
- source navigation: `SOURCE_MAP.md`;
- standards/dependency/external evidence: `REFERENCE_PROJECTS.md`;
- lazy durable README/docs/website/publication idea capture: `PUBLIC_CONTENT_IDEAS.md` plus focused `.agent/public-content-ideas/**` shards.

Operational workflow/artifact/public-content owners do not consume architecture-doc slots.

## Architecture ID Rule

Every stable architecture boundary ID has exactly one authoritative owner under `architecture/`. Other documents may cite an ID, summarize it for routing, or turn it into a checklist item, but must not restate its full rule as alternate authority.

`architecture/API_CHECKLIST.md` is an operational gate derived from architecture owners; it owns no competing architecture rules.

## Loading Protocol

1. Identify the task type and select **one primary architecture owner** below.
2. Load that owner.
3. Add up to two supporting architecture docs only if the task actually crosses their boundaries.
4. Stop at decision-complete context.

Default max active architecture docs: `3`.

## Current ID Ownership

| ID range | Owning chunk | Summary |
|---|---|---|
| `ARCH-001`-`ARCH-005` | `architecture/ARCHITECTURE.md` | Package purpose, layer roles, canonical-vs-ergonomic surfaces, application layer, incremental delivery |
| `SPEC-001`-`SPEC-006` | `architecture/SPEC_ALIGNMENT.md` | Standards evidence, browser semantics, naming, compatibility, project-owned extensions |
| `MODULE-001`-`MODULE-007` | `architecture/MODULES.md` | SwiftPM target ownership, dependency direction, API-family placement, exports and tests |
| `FOUNDATION-001`-`FOUNDATION-006` | `architecture/FOUNDATION_RULES.md` | JavaScriptKit dependency/re-export, shared bridge primitives, feature-wrapper boundary, Foundation policy |
| `BRIDGE-001`-`BRIDGE-008` | `architecture/RUNTIME_BRIDGE.md` | JS value/object/closure lifetime, promises, async/await, callbacks, wasm/native behavior |
| `CONC-001`-`CONC-008` | `architecture/CONCURRENCY.md` | Swift 6.4 strict concurrency, isolation, Sendable, structured concurrency, cancellation |
| `PERF-001`-`PERF-010` | `architecture/PERFORMANCE.md` | Wasm size, source topology, structural efficiency, generic/overload/dependency cost |
| `API-001`-`API-010` | `architecture/API_DESIGN_RULES.md` | Public wrapper identity, canonical surface, types, options, async-first API, ergonomics |
| `EVENT-001`-`EVENT-007` | `architecture/EVENT_MODEL.md` | Event ownership, listener identity/options, propagation, closure lifetime |
| `DOM-001`-`DOM-006` | `architecture/DOM_MODEL.md` | DOM ownership, hierarchy, property/attribute semantics, integration |
| `CSS-001`-`CSS-006` | `architecture/CSS_MODEL.md` | Typed CSS ownership, serialization, composition, DOM integration |
| `FORBID-001`-`FORBID-012` | `architecture/FORBIDDEN_PATTERNS.md` | Acceptance-blocking semantic, ownership, dependency, concurrency, API-duplication, and performance patterns |

## Task-Type Routing

Load one primary chunk and normally no more than two supporting chunks.

| Task / question | Primary owner | Supporting owners when needed |
|---|---|---|
| Package/layer/application-composition boundary | `ARCHITECTURE.md` | `MODULES.md`, relevant focused owner |
| New browser API wrapper or public API shape | `API_DESIGN_RULES.md` | `SPEC_ALIGNMENT.md`, `MODULES.md` |
| Standards/name/behavior compatibility question | `SPEC_ALIGNMENT.md` | `API_DESIGN_RULES.md`, relevant focused owner |
| Target creation, placement, import, dependency, export | `MODULES.md` | `ARCHITECTURE.md`, `FOUNDATION_RULES.md` |
| Shared conversion/interop primitive | `FOUNDATION_RULES.md` | `RUNTIME_BRIDGE.md`, `PERFORMANCE.md` when dependency/import cost changes |
| `JSValue`/`JSObject`/`JSClosure`, promise, callback, wasm behavior | `RUNTIME_BRIDGE.md` | `FOUNDATION_RULES.md`, relevant API owner |
| Swift 6 isolation, Sendable, task/cancellation ownership | `CONCURRENCY.md` | `RUNTIME_BRIDGE.md`, relevant focused owner |
| Wasm size, source-file topology, structural efficiency, overload/generic/dependency cost | `PERFORMANCE.md` | relevant semantic owner, `MODULES.md` when target graph changes |
| Event type/listener/attach/detach/options | `EVENT_MODEL.md` | `RUNTIME_BRIDGE.md`, `DOM_MODEL.md` for DOM events |
| Element/document/window/tree/attributes | `DOM_MODEL.md` | `EVENT_MODEL.md`, `RUNTIME_BRIDGE.md` |
| CSS values/properties/rules/serialization | `CSS_MODEL.md` | `SPEC_ALIGNMENT.md`, `DOM_MODEL.md` |
| Forbidden-pattern or acceptance audit | `FORBIDDEN_PATTERNS.md` | exact affected owner(s) |
| Cross-cutting documentation/control-plane migration | this index | affected owner chunks; context-budget escalation is explicit |

## Governance and Operational Routing

| Need | Route |
|---|---|
| Long-term modernization/milestone sequence | `ROADMAP.md` |
| Development flow | `WORKFLOW.md` + `DEVELOPMENT_PHASES.md` |
| Non-trivial iterative LLM/coding-agent work | `DEVELOPMENT_ORCHESTRATION.md` + `ARTIFACTS_WORKFLOW.md` |
| Linked worktrees / parallel lanes | `PARALLEL_DEVELOPMENT.md` |
| Validation | `VALIDATION_RULES.md` |
| Formal patch review | `PATCH_REVIEW_RULES.md` |
| Repeated implementation procedure | `SKILL_INDEX.md` |
| Source ownership/navigation | `SOURCE_MAP.md` |
| Technical debt | `TECH_DEBT.md` |
| Active task state | `TASKS.md` |
| Unresolved architecture choices | `OPEN_DECISIONS.md` |
| Standards/dependency/external evidence | `REFERENCE_PROJECTS.md` |
| Lazy durable public-content capture | `PUBLIC_CONTENT_IDEAS.md` + relevant shard after a positive capture check |
| New architecture owner / structured task scaffold | `TEMPLATE_INDEX.md` |

## Owner Split and Self-Maintenance

Create or split an owner only when it controls a genuinely independent concept and improves routing. Move IDs rather than copying rules, update this index and direct links in the same task, and do not create empty future owner chunks.

## Default Context Budget

Ordinary work uses **1 primary + at most 2 supporting architecture chunks**. Operational orchestration/artifact/public-content owners do not consume those slots. The public-content bank remains zero-by-default. Cross-cutting audits may exceed the architecture budget deliberately; see `CONTEXT_LOADING_RULES.md` and `CONTEXT_BUDGET.md`.
