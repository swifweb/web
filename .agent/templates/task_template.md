# Task Template

Use for a structured active task when a compact sentence in `TASKS.md` is insufficient.

```markdown
## [TASK-ID] - [Title]

- **Status:** [Approved / Blocked / In progress]
- **Goal:** [Concrete behavior or repository outcome]
- **Approved scope:** [Exact paths/area]
- **Non-scope:** [Explicit deferred/forbidden work]
- **Primary owner/IDs:** [Architecture owner and IDs]
- **Supporting context:** [At most two supporting architecture owners by default]
- **Plan:** [Planning artifact or reviewed outline]
- **Validation:** [Specific build/test/browser/runtime/static checks]
- **Stop conditions:** [Conditions requiring re-plan or maintainer decision]
- **Completion evidence:** [Exact accepted result required]
```

Rules:

- `TASKS.md` contains active maintainer-approved executable work only.
- Do not put ideas or architecture debates here; use `TODO.md` or `OPEN_DECISIONS.md`.
- Detailed iterative implementation mechanics belong in numbered `.artifacts/**` task files rather than bloating stable `TASKS.md`.
- On completion, remove the active entry. Add a compact `TASKS_ARCHIVE.md` entry only if the outcome is useful to future agents.
