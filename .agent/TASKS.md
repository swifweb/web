# Active Tasks

Active, maintainer-approved, executable work only.

## M1 — Strict Concurrency Foundation

- **Status:** ACTIVE / OWNERSHIP MIGRATION
- **Roadmap owner:** ROADMAP.md — M1
- **Goal:** eliminate project-owned unchecked concurrency escape hatches and make browser/global ownership truthful under Swift 6.4 strict concurrency without incorrectly serializing worker-capable APIs.
- **Primary architecture owner:** architecture/CONCURRENCY.md
- **Supporting owners:** architecture/RUNTIME_BRIDGE.md, relevant focused browser owner, VALIDATION_RULES.md
- **Verified current frontier:** project-owned `@unchecked Sendable` remains only on `History`, `Navigator`, and `Location`; Storage singletons already use accepted truthful `@MainActor` ownership.
- **Initial executable work:** audit ownership, callers, JS/state lifetime, and actual browser execution context for `History`, `Navigator`, and `Location`; split corrections into bounded independently auditable slices rather than applying one blanket actor annotation.
- **Hard constraints:** do not use `@MainActor`, `@unchecked Sendable`, `nonisolated(unsafe)`, locks, detached tasks, or equivalent mechanisms merely to silence diagnostics; worker-capable APIs must retain truthful worker ownership.
- **Acceptance direction:** zero project-owned unchecked concurrency escape hatches unless an explicit reviewed boundary proof demonstrates one is unavoidable; focused native/Wasm validation and independent source/Git audit for each accepted slice.
- **Git gates:** no staging/commit/push unless separately authorized.

Use templates/task_template.md when a future task needs more than a compact sentence. On completion, remove active entries; add a short outcome to TASKS_ARCHIVE.md only when future agents benefit from knowing it existed.
