# Project Memory

Durable, non-obvious current-state facts useful beyond immediate source and Git inspection.

## Current Package Facts

- The Swift package is named `web` and currently uses Swift tools version 6.4.
- JavaScriptKit `0.26.2` is the sole declared external package dependency; `WebFoundation` is the target that directly declares its products. `Package.swift` is the dependency-version authority; an ignored local `Package.resolved` may be stale.
- `WebFoundation/Exports.swift` re-exports JavaScriptKit, so feature targets commonly access `JSValue`, `JSObject`, and `JSClosure` through `WebFoundation`.
- Production targets are organized as core layers (`WebFoundation`, `Events`, `DOMEvents`, `DOM`, `CSS`, `Web`) plus focused Web API and worker targets.
- The repository currently contains `WebTests` and `ServiceWorkerTests`; current `Package.swift` declares only `WebTests`, so ServiceWorker test-source participation is not currently aligned with the manifest.
- Production `Sources/**` currently contains 390 Swift files.
- The browser/Wasm production path has no broad `Foundation` dependency. `Sources/Web/WebApp.swift` retains one native-only `import Foundation` guarded by `#if !arch(wasm32)`; it is excluded from the Wasm production closure.
- Current source contains 78 direct `import FoundationEssentials` sites. `FoundationEssentials` remains allowed for concrete capabilities; the accepted full-DX size baseline intentionally preserves the current public conveniences rather than deleting them solely to collapse the Foundation runtime closure.

## Canonical Development Environment

- SwifWeb is built/tested in the Web DevContainer supplied by Swift Stream IDE; host macOS Swift/Xcode is not the project acceptance environment.
- The current IDE Web DevContainer family uses `swiftstream/web-dev:noble`, backed by the Noble/Ubuntu 24.04 image line and generated Swift/Wasm toolchain environment variables.
- DevContainer configuration is generated execution state and may evolve independently of the repository's stable architecture docs; validate it against the current IDE generator before a toolchain migration or acceptance run.
- The maintainer-selected primary modernization toolchain is Swift 6.4. M0 closed CLEAN on 2026-11-23 with the checked-out canonical DevContainer aligned to Swift 6.4.3 and the official `swift-6.4.3-RELEASE_wasm` SDK; accepted evidence includes a clean native package build, WebTests 4/4, representative Web/Worker/SharedWorker Wasm target builds, and the full-DX Wasm-size baseline.

## Durable Architectural Facts

- SwifWeb is wrapper-first and standards-aligned: canonical browser behavior is the authority, while Swift ergonomics are additive.
- `WebFoundation` owns shared JavaScript interop policy and primitives, but feature wrappers legitimately perform API-specific JavaScript calls through that dependency.
- `Web` owns project-specific application composition, routing, middleware, localization, and preview support; those are SwifWeb framework facilities, not claimed browser standards.
- The manifest contains both newer family targets such as `WorkersAPI` and compatibility/specialized targets such as `Worker`, `SharedWorker`, and `ServiceWorker`; placement changes require an explicit migration rather than assumptions from naming alone.
- Current strict-concurrency integration has no project-owned `@unchecked Sendable`, `nonisolated(unsafe)`, or `@preconcurrency` occurrences in production `Sources/**`. Window-realm `History`, `Location`, and `Navigator` are explicitly `@MainActor`, while worker-specific location/navigation wrappers remain separate.
- `JavaScriptError` is a transferable textual snapshot: it stores `description`, optional `message`, and optional `stack`, and intentionally retains no raw `JSValue`. JavaScriptKit remains exact `0.26.2`; dependency modernization is deferred rather than used to mask this boundary.
- Shared `JSValuable`, `Storageable`, `AnyStorageValue` and `EventTarget` contracts are realm-neutral; Window/DOM concrete owners use Swift 6.4 isolated conformances. Worker-capable `Worker`, `SharedWorker`, `XMLHttpRequest`, `ServiceWorkerRegistration` and `ServiceWorker` are not globally MainActor. This is ownership, not a guarantee of Sendable transfer or listener-lifetime correctness.

## Maintenance Reality

- The codebase spans many independently packaged Web API surfaces and contains legacy variation in style and wrapper completeness.
- Source topology is intentionally not one-type-per-file: large homogeneous catalogs such as `CSS/CSSProperties.swift` (~21k lines) and `DOM/Elements.swift` (~3.3k lines) are established project precedent; topology changes are driven by coherent ownership, navigation, dependency shape, structural efficiency, and relevant Wasm-size evidence rather than normalized aesthetically.
- Current source and `Package.swift` remain the implementation truth. Stable docs describe boundaries and navigation; they do not certify that every wrapper is complete or fully spec-conformant.

## Scope Rule

Do not store task logs, command output, exhaustive file lists, open decisions, or future ideas here. Use Git/source, `.artifacts/**`, `OPEN_DECISIONS.md`, `TODO.md`, or `TECH_DEBT.md` as appropriate.
