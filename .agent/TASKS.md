# Active Tasks

Active, maintainer-approved, executable work only.

## M0 — Swift 6.4 Canonical DevContainer Baseline

- **Status:** ACTIVE / RESEARCH + EXECUTION CONTRACT
- **Roadmap owner:** ROADMAP.md — M0
- **Goal:** Establish Swift 6.4 as the authoritative SwifWeb Docker/DevContainer execution baseline and capture a read-only compile/test/Wasm/performance diagnostic census before production migration.
- **Primary architecture owners:** architecture/CONCURRENCY.md, architecture/PERFORMANCE.md
- **Supporting owners:** VALIDATION_RULES.md, architecture/MODULES.md, architecture/FOUNDATION_RULES.md
- **Environment authority:** current Swift Stream IDE Web DevContainer generator + swiftstream/web-dev:noble
- **Required static work:** derive/freeze the exact current Swift 6.4 Web DevContainer contract, compare it with the checked-out generated SwifWeb state, define exact Docker/runtime probes, preserve all unrelated user work.
- **Required delegated execution:** Docker/DevContainer toolchain/runtime/package/Wasm probes only; use surgical Codex/Luna tasks because CodexMCP2 has no process/Docker execution capability.
- **No source repair during baseline:** M0 diagnostic execution must not modify production Swift, tests, or Package.swift merely to make the probe pass.
- **Completion evidence:** verified Swift 6.4 container identity/toolchain/SDK, package resolution result, complete compiler/test/Wasm diagnostics, clean-build and representative incremental-build timing evidence where available, baseline final Wasm byte size, cleanup PASS, independent Sol audit CLEAN.
- **Git gates:** no staging/commit/push unless separately authorized.

Use templates/task_template.md when a future task needs more than a compact sentence. On completion, remove active entries; add a short outcome to TASKS_ARCHIVE.md only when future agents benefit from knowing it existed.
