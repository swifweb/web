# Active Tasks

Active, maintainer-approved, executable work only.

## M1 — Strict Concurrency Foundation

- **Status:** ACTIVE / REALM OWNERSHIP + LISTENER LIFETIME
- **Roadmap owner:** ROADMAP.md — M1
- **Goal:** finish truthful Swift 6.4 concurrency ownership across shared JavaScript bridge/event infrastructure without imposing Window-main isolation on worker-capable APIs, then make callback/listener lifetime and cancellation semantics explicit.
- **Primary architecture owner:** architecture/CONCURRENCY.md
- **Supporting owners:** architecture/RUNTIME_BRIDGE.md, architecture/EVENT_MODEL.md, VALIDATION_RULES.md
- **Verified completed state:** production `Sources/**` contains zero project-owned `@unchecked Sendable`, zero `nonisolated(unsafe)`, and zero `@preconcurrency`; Window-realm `History`, `Location`, and `Navigator` use accepted `@MainActor` ownership; `JavaScriptError` stores only transferable textual snapshot state and retains no raw `JSValue`.
- **Verified current ownership frontier:** `JSValuable`, `Storageable`, and `EventTarget` are globally `@MainActor`, while `WorkersAPI.Worker`, `WorkersAPI.SharedWorker`, `XMLHttpRequest`, and `ServiceWorkerRegistration` are worker-capable/non-Window Web APIs that conform through those protocols. This must be re-audited under `CONC-002`/`CONC-007` instead of assuming the earlier blanket isolation remains semantically valid.
- **Verified current listener frontier:** `EventListenerContainer` currently removes every Swift handler after each dispatch, so ordinary non-`once` handlers become one-shot. Its one-`JSClosure`-per-event-name model also coalesces listener identity/options that the DOM model distinguishes by callback and capture; current tests contain no EventTarget listener regression coverage.
- **Next executable work:** run a disposable Swift 6.4 native/Wasm design probe for a realm-neutral shared protocol boundary with actor-isolated conformances only where ownership is real; use the result to freeze the smallest source migration. Then correct EventTarget registration identity/lifetime semantics with focused tests and browser/Wasm validation.
- **Hard constraints:** do not reintroduce unchecked/unsafe/preconcurrency suppression; do not force worker-capable APIs onto `@MainActor`; do not weaken DOM listener `once`, capture, signal, callback-identity, or removal semantics merely to fit the existing storage model.
- **Git gates:** logical accepted units may be staged/committed under current maintainer delegation and COMMIT_RULES; push/tag/publication remain explicitly maintainer-authorized only.

Use templates/task_template.md when a future task needs more than a compact sentence. On completion, remove active entries; add a short outcome to TASKS_ARCHIVE.md only when future agents benefit from knowing it existed.
