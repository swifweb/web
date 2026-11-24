# Active Tasks

Active, maintainer-approved, executable work only.

## M1 — Strict Concurrency Foundation

- **Status:** ACTIVE / LISTENER LIFETIME
- **Roadmap owner:** ROADMAP.md — M1
- **Goal:** finish truthful Swift 6.4 concurrency ownership across shared JavaScript bridge/event infrastructure without imposing Window-main isolation on worker-capable APIs, then make callback/listener lifetime and cancellation semantics explicit.
- **Primary architecture owner:** architecture/CONCURRENCY.md
- **Supporting owners:** architecture/RUNTIME_BRIDGE.md, architecture/EVENT_MODEL.md, VALIDATION_RULES.md
- **Verified completed state:** production `Sources/**` contains zero project-owned `@unchecked Sendable`, zero `nonisolated(unsafe)`, and zero `@preconcurrency`; Window-realm `History`, `Location`, and `Navigator` use accepted `@MainActor` ownership; `JavaScriptError` retains only transferable textual snapshot state. Wave 03 closed CLEAN: shared `JSValuable`, `Storageable`, `AnyStorageValue` and `EventTarget` are realm-neutral, DOM concrete conformances isolated, worker-capable APIs not globally MainActor. Accepted native and Wasm DOM/Web builds and native tests 4/4. Realm-neutral is not Sendable.
- **Verified current listener frontier:** `EventListenerContainer` removes every Swift handler after dispatch; event-name coalescing loses callback/capture/options identity. `Storage.Value.shutdown()` does not forward nested `AnyStorageValue.shutdown()`. Generic listener cleanup, actual JS receiver/identity, abort integration and affected owner teardown require review. Existing ForEach capture warnings and other retained callback owners remain lifetime-review work; no browser semantic acceptance yet.
- **Next executable work:** design and independently review the EventTarget/Storage lifetime wave under EVENT-002/003/004/006, BRIDGE-002/003/005 and CONC-008. Preserve fluent compatibility where truthful; define exact removable registration identity, option omission, persistent/once behavior, supported AbortSignal, deterministic detach/release, actor-correct storage cleanup and focused native/Wasm/browser tests. Freeze affected owners and API decisions before implementation.
- **Hard constraints:** do not reintroduce unchecked/unsafe/preconcurrency suppression; do not force worker-capable APIs onto `@MainActor`; do not weaken DOM listener `once`, capture, signal, callback-identity, or removal semantics merely to fit the existing storage model.
- **Git gates:** logical accepted units may be staged/committed under current maintainer delegation and COMMIT_RULES; push/tag/publication remain explicitly maintainer-authorized only.

Use templates/task_template.md when a future task needs more than a compact sentence. On completion, remove active entries; add a short outcome to TASKS_ARCHIVE.md only when future agents benefit from knowing it existed.
