# Active Tasks

Active, maintainer-approved, executable work only.

## M1 — Strict Concurrency Foundation

- **Status:** ACTIVE / REMAINING CALLBACK LIFETIME
- **Roadmap owner:** ROADMAP.md — M1
- **Goal:** finish truthful Swift 6.4 concurrency ownership across shared JavaScript bridge/event infrastructure without imposing Window-main isolation on worker-capable APIs, then finish the callback/listener lifetime and cancellation surfaces intentionally left outside the accepted EventTarget/Storage wave.
- **Primary architecture owner:** architecture/CONCURRENCY.md
- **Supporting owners:** architecture/RUNTIME_BRIDGE.md, architecture/EVENT_MODEL.md, VALIDATION_RULES.md
- **Verified completed state:** production `Sources/**` contains zero project-owned `@unchecked Sendable`, zero `nonisolated(unsafe)`, and zero `@preconcurrency`; Window-realm `History`, `Location`, and `Navigator` use accepted `@MainActor` ownership; `JavaScriptError` retains only transferable textual snapshot state. Wave 03 closed CLEAN: shared `JSValuable`, `Storageable`, `AnyStorageValue` and `EventTarget` are realm-neutral, DOM concrete conformances isolated, worker-capable APIs not globally MainActor. Realm-neutral is not Sendable.
- **Accepted Wave 04 state:** EventTarget/DOM EventTarget registration now has stable callback/capture/options identity, persistent/once semantics, actual receiver preservation, supported abort cleanup and deterministic owner teardown; Storage shutdown forwards nested owned values with actor-correct cleanup; the bounded specialized ServiceWorker/XHR/Worker owner migrations in the accepted production plan are integrated. T05 source/native/Wasm acceptance passed, and T06 JavaScriptKit 0.64 browser acceptance passed in both normal WeakRef and manual-release modes with 165/165 page cases and 74/74 worker cases, followed by a CLEAN independent final Sol evidence audit.
- **Dependency state:** JavaScriptKit is exact `0.64.0`. The post-T06 compatibility investigation proved exact `swift-syntax 603.0.2` host macro compilation and the JavaScriptEventLoop Wasm scheduler under Swift 6.3.3, while the full Swift 6.4.3 control lane passed. The macro/swift-syntax cold-build tax is real, but the accepted current release candidate remains on JavaScriptKit 0.64.0; any from-scratch SwiftStream JavaScript runtime investigation is separate R&D, not this M1 wave.
- **Remaining M1 frontier:** review and bound callback/lifetime surfaces explicitly excluded from Wave 04, including existing `ForEach` capture warnings, standalone `EventListener`, remaining API-specific callback owners, and unrelated Worker rejection-property mapping where relevant. Do not reopen accepted generic EventTarget/Storage semantics without new evidence.
- **Next executable work:** inventory the remaining callback owners against CONC-008 / EVENT-006 / BRIDGE lifetime rules, classify which are true M1 blockers versus later API-family work, then freeze the smallest next bounded wave. Preserve the accepted JavaScriptKit 0.64/T06 baseline while doing so.
- **Hard constraints:** do not reintroduce unchecked/unsafe/preconcurrency suppression; do not force worker-capable APIs onto `@MainActor`; do not weaken accepted DOM listener `once`, capture, signal, callback-identity, receiver, removal, or deterministic cleanup semantics.
- **Git gates:** logical accepted units may be staged/committed under current maintainer delegation and COMMIT_RULES; push/tag/publication remain explicitly maintainer-authorized only.

Use templates/task_template.md when a future task needs more than a compact sentence. On completion, remove active entries; add a short outcome to TASKS_ARCHIVE.md only when future agents benefit from knowing it existed.
