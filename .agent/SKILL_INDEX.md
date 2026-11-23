# Skill Index

Skills are focused procedures, not architecture authority. Load at most one by default; a task that genuinely needs another procedure should switch skills for that step or explain the context-budget escalation.

## Load Policy

1. Start from `AGENTS.md` and `ARCH_INDEX.md`.
2. Keep the already selected primary architecture owner.
3. Add supporting architecture docs only when the task actually needs them; default maximum remains three total.
4. Load **one** skill only when a concrete operational procedure applies.

## Task Routing

| Task family | Primary architecture owner | Skill |
|---|---|---|
| New/materially changed browser API wrapper | `API_DESIGN_RULES.md` | `skills/web_api_wrapper_skill.md` |
| JavaScript value/object/closure, promise, callback, wasm bridge | `RUNTIME_BRIDGE.md` | `skills/js_bridge_skill.md` |
| Swift 6 isolation/Sendable/task/cancellation work | `CONCURRENCY.md` | use the focused implementation/review skill already appropriate to the changed subsystem |
| Wasm-size/dependency/source-topology optimization | `PERFORMANCE.md` | use the focused implementation/review skill already appropriate to the changed subsystem |
| Event wrapper/listener/options/removal | `EVENT_MODEL.md` | `skills/event_handling_skill.md` |
| DOM element/tree/document/window work | `DOM_MODEL.md` | `skills/dom_tree_manipulation_skill.md` |
| CSS typed values/properties/rules/serialization | `CSS_MODEL.md` | `skills/css_composition_skill.md` |
| Durable documentation synchronization | affected owner(s) | `skills/documentation_sync_skill.md` |
| Concrete patch/change-set review | affected owner(s) | `skills/patch_review_skill.md` |

## Governance Routing

- Product/package/module naming -> `PRODUCT_IDENTITY.md`.
- Long-term modernization sequencing -> `ROADMAP.md`.
- Source ownership/navigation -> `SOURCE_MAP.md`.
- Technical debt -> `TECH_DEBT.md`.
- Commit/Git rules -> `COMMIT_RULES.md`.
- Validation -> `VALIDATION_RULES.md`.
- Formal review contract -> `PATCH_REVIEW_RULES.md`.
- Linked-worktree workflow -> `PARALLEL_DEVELOPMENT.md`.
- Templates -> `TEMPLATE_INDEX.md`.

Do not create a new skill until repeated work exposes a stable reusable procedure not already covered by an owner, checklist, or existing skill. A skill cannot override the owning architecture contract.
