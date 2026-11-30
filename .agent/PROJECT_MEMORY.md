# Project Memory

Durable, non-obvious current-state facts useful beyond immediate source and Git inspection.

## Current Package Facts

- The Swift package is named `web` and currently uses Swift tools version 6.4.
- JavaScriptKit `0.64.0` is the sole declared external package dependency; `WebFoundation` is the target that directly declares its products. SwifWeb currently declares macOS 13 as its minimum platform. `Package.swift` is the durable dependency-version authority; the current validated local `Package.resolved` pins JavaScriptKit `0.64.0` at `0628da70ac182ec34adfa8731195c9c5a82ef83a` and swift-syntax `603.0.2` at `79e4b74a295b6eb74a8b585e3a39d29e70c1dbd1`.
- `WebFoundation/Exports.swift` re-exports JavaScriptKit, so feature targets commonly access `JSValue`, `JSObject`, and `JSClosure` through `WebFoundation`.
- Production targets are organized as core layers (`WebFoundation`, `Events`, `DOMEvents`, `DOM`, `CSS`, `Web`) plus focused Web API and worker targets.
- The repository currently contains `WebTests` and `ServiceWorkerTests`; current `Package.swift` declares only `WebTests`, so ServiceWorker test-source participation is not currently aligned with the manifest.
- Production `Sources/**` currently contains 394 Swift files.
- The browser/Wasm production path has no broad `Foundation` dependency. For Apple/native portability, 79 source sites now use `#if canImport(FoundationEssentials)` with a `Foundation` fallback; Wasm resolves the `FoundationEssentials` branch. `Sources/Web/WebApp.swift` also retains its separate native-only `import Foundation` guarded by `#if !arch(wasm32)`. Recovery12 compiled the full normal/manual Wasm production graph with this arrangement.
- Current source contains 79 direct `import FoundationEssentials` sites. `FoundationEssentials` remains allowed for concrete capabilities; the accepted full-DX size baseline intentionally preserves the current public conveniences rather than deleting them solely to collapse the Foundation runtime closure.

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
- `JavaScriptError` is a transferable textual snapshot: it stores `description`, optional `message`, and optional `stack`, and intentionally retains no raw `JSValue`. JavaScriptKit is now exact `0.64.0`; the migration was independently root-caused from the Swift 6.4.3 Wasm executor incompatibility in `0.26.2`, then qualified and canonically validated before browser re-acceptance.
- Shared `JSValuable`, `Storageable`, `AnyStorageValue` and `EventTarget` contracts are realm-neutral; Window/DOM concrete owners use Swift 6.4 isolated conformances. Worker-capable `Worker`, `SharedWorker`, `XMLHttpRequest`, `ServiceWorkerRegistration` and `ServiceWorker` are not globally MainActor. This is ownership, not a guarantee of Sendable transfer or listener-lifetime correctness.

## Maintenance Reality

- The codebase spans many independently packaged Web API surfaces and contains legacy variation in style and wrapper completeness.
- Source topology is intentionally not one-type-per-file: large homogeneous catalogs such as `CSS/CSSProperties.swift` (~21k lines) and `DOM/Elements.swift` (~3.3k lines) are established project precedent; topology changes are driven by coherent ownership, navigation, dependency shape, structural efficiency, and relevant Wasm-size evidence rather than normalized aesthetically.
- Current source and `Package.swift` remain the implementation truth. Stable docs describe boundaries and navigation; they do not certify that every wrapper is complete or fully spec-conformant.

## Scope Rule

Do not store task logs, command output, exhaustive file lists, open decisions, or future ideas here. Use Git/source, `.artifacts/**`, `OPEN_DECISIONS.md`, `TODO.md`, or `TECH_DEBT.md` as appropriate.