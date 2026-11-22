# Template Index

Templates are governance scaffolds. They help draft safe changes but do not override architecture owners.

## Current Templates

- New architecture owner:
  - `.agent/templates/architecture_chunk_template.md`
  - Use only when an independently owned architecture concept genuinely needs a new stable owner.

- Structured active task:
  - `.agent/templates/task_template.md`
  - Use when a task needs more than a compact entry and the work has explicit maintainer approval.

## Context Rule Before Using a Template

1. Keep the primary owner already selected through `ARCH_INDEX.md`.
2. Add only the supporting contracts the concrete task needs, within the normal three-architecture-doc budget.
3. Load at most one operational skill by default.
4. A template may organize a proposal or task; it does not authorize architecture, source mutation, or Git operations.
