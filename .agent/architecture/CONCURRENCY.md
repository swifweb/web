# Concurrency Architecture

Authoritative owner for SwifWeb Swift 6 concurrency semantics.

## Scope

This owner governs actor/global-actor isolation, Sendable boundaries, structured concurrency, Swift task cancellation, and the relationship between Swift concurrency and browser execution contexts.

JavaScript value/lifetime semantics remain owned by `RUNTIME_BRIDGE.md`; DOM/event semantics remain in their focused owners.

## Stable Boundary Rules

### CONC-001 — Swift 6.4 strict-concurrency baseline

New and migrated SwifWeb code is designed for Swift 6.4 strict concurrency. Do not rely on older language-mode permissiveness as a migration strategy.

### CONC-002 — Isolation follows browser ownership

Use actor/global-actor isolation only when it matches the real execution owner.

DOM/window/document and other browser-main-context state may be `@MainActor` when that reflects actual ownership.

Worker-capable APIs must not be forced onto `@MainActor` merely to silence diagnostics.

### CONC-003 — Real Sendable semantics

Values crossing isolation boundaries must be genuinely safe to transfer.

Project-owned `@unchecked Sendable`, `nonisolated(unsafe)`, unsafe continuations, locks, detached tasks, or equivalent escape hatches are not normal migration tools. They require explicit reviewed proof that the unsafe boundary is unavoidable and semantically correct.

### CONC-004 — Structured concurrency first

Prefer structured `async/await`, child tasks, task groups, and explicit cancellation/lifetime ownership over callback pyramids, detached tasks, or ad-hoc synchronization.

One-shot asynchronous Web operations should project naturally into throwing/non-throwing async Swift APIs.

### CONC-005 — Ongoing events are not fake one-shot async calls

Do not force long-lived browser event streams into one-shot async functions.

Event/listener APIs may retain closure-based semantics where that is the natural model. An `AsyncSequence` projection may be added when independently designed for buffering, cancellation, detach identity, backpressure expectations, and lifetime cleanup.

### CONC-006 — Cancellation is semantic

Swift task cancellation maps to browser cancellation only where a real underlying abort/cancel mechanism exists.

Do not pretend a JavaScript operation was cancelled if the browser operation continues.

Where supported, cancellation ownership should compose with the appropriate Web primitive such as an abort signal/controller rather than inventing a second cancellation model.

### CONC-007 — MainActor is ownership, not a compiler workaround

Do not annotate broad shared infrastructure with `@MainActor` merely because current callers happen to be UI/browser-main-context code.

Use the narrowest truthful isolation owner.

### CONC-008 — Closure capture and task lifetime remain explicit

Async/await does not eliminate lifetime hazards.

Retained JS closures, event listeners, Swift Tasks, continuations, and async-sequence producers/consumers need explicit owner, cancellation, teardown, and capture behavior.

## Completion Direction

The modernization target is zero project-owned unchecked concurrency escape hatches unless a specific reviewed Web/JavaScriptKit boundary proves one unavoidable.

## Related Owners

- `RUNTIME_BRIDGE.md` — JavaScript value/object/closure/promise runtime semantics
- `EVENT_MODEL.md` — event/listener lifetime and detach semantics
- `DOM_MODEL.md` — DOM ownership
- `PERFORMANCE.md` — concurrency design impact on Wasm size, dependency shape, and structural efficiency
