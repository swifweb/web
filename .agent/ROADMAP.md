# SwifWeb Roadmap

Stable maintainer-approved modernization direction for SwifWeb.

This file owns sequencing and milestone intent. Architecture contracts remain owned by the relevant `architecture/*.md` documents, and executable current work remains owned by `TASKS.md`.

## North Star

SwifWeb should be the modern Swift-native browser/Web-platform framework for developers who want Web capabilities without abandoning Swift ergonomics.

The long-term product target is:

- Swift 6.4 as the primary development and migration baseline;
- full Swift 6 strict-concurrency correctness;
- async/await-first one-shot asynchronous APIs;
- no broad `Foundation` dependency in the browser/Wasm production path;
- `FoundationEssentials` only where its concrete capabilities are justified;
- standards-current coverage across the relevant Web platform;
- broad, natural Swift conveniences and shorthands familiar to iOS/Swift developers;
- comprehensive meaningful tests;
- browser/Wasm behavior validated in the canonical Docker DevContainer;
- final `.wasm` size, dependency shape, and maintainable source structure treated as product-quality concerns, not afterthoughts.

## Non-Negotiable Execution Baseline

SwifWeb compile/test/Wasm/browser acceptance runs only through the canonical Web DevContainer supplied by Swift Stream IDE.

Host macOS Swift/Xcode builds are not SwifWeb acceptance evidence.

The current primary migration toolchain is **Swift 6.4**. Older toolchains may be used only for explicitly approved compatibility investigations after the Swift 6.4 baseline is clean.

## Continuous Gates

Every substantial milestone must preserve or improve:

1. standards correctness;
2. Swift 6 concurrency correctness;
3. final Wasm size;
4. dependency/import minimality;
5. maintainable source topology;
6. test confidence;
7. Swift developer ergonomics.

A milestone is not complete when it merely compiles.

## M0 — Swift 6.4 Canonical DevContainer Baseline

**Status: COMPLETED — 2026-11-23.**

Goal: establish one trustworthy execution environment before further production migration.

Required outcomes:

- derive the current Web DevContainer contract from Swift Stream IDE;
- align generated SwifWeb DevContainer state to Swift 6.4;
- verify the expected `swiftstream/web-dev:noble` runtime/image contract;
- verify the actual Swift 6.4 toolchain inside the container;
- verify the installed WebAssembly SDK/tooling;
- resolve the package without modifying production source;
- capture the baseline final Wasm-size measurement;
- capture the complete Swift 6.4 compiler/test/Wasm diagnostic census;
- do not fix production diagnostics during the baseline probe.

M0 is complete. The accepted baseline is Swift 6.4.3 in the canonical Web DevContainer with the official `swift-6.4.3-RELEASE_wasm` SDK, clean native package build, WebTests 4/4, representative Web/Worker/SharedWorker Wasm builds, and an accepted full-DX Wasm-size baseline.

M1 is the active roadmap milestone.

## M1 — Strict Concurrency Foundation

Goal: make concurrency ownership truthful under Swift 6.4 strict concurrency.

Priority order:

1. `WebFoundation` shared state/bridge primitives;
2. existing browser/global singleton ownership;
3. the remaining project-owned `@unchecked Sendable` conformances;
4. DOM/window/document/event main-context ownership;
5. worker-specific ownership that must not be incorrectly forced onto `@MainActor`;
6. callback/listener/task lifetime and cancellation boundaries;
7. unsafe/nonisolated escape hatches.

Completion target:

- no project-owned `@unchecked Sendable`, `nonisolated(unsafe)`, or equivalent compiler-silencing escape hatch without an explicit reviewed boundary proof;
- no accidental global serialization of worker-capable APIs;
- actor/global-actor isolation reflects actual browser execution ownership;
- representative strict-concurrency tests and Wasm builds pass.

## M2 — Foundation-Free Production Surface

Goal: eliminate the broad `Foundation` module from the SwifWeb browser/Wasm production path.

Current verified broad-Foundation dependency:

- none. Accepted M2 FOUND-001 removed the serializer `Foundation.CharacterSet` / `addingPercentEncoding` dependency, and accepted FOUND-002 removed the unsupported String API dependencies without reintroducing broad `Foundation`.

M2 milestone closure still requires an explicit completion review against the full completion target below.

Completion target:

- zero browser/Wasm-reachable `import Foundation`;
- zero browser/Wasm-reachable symbol-qualified `Foundation.*` production dependencies;
- any native-only guarded `Foundation` use remains concretely justified and unreachable from `wasm32`;
- no transitive design assumption that requires the broad Foundation module in the browser/Wasm closure;
- `FoundationEssentials` imports are used only when actually required;
- replacements are standards-correct and reviewed for Wasm-size, dependency-closure, and structural-efficiency impact.

## M3 — Async/Await-First Runtime Bridge

Goal: expose modern Swift asynchronous APIs without duplicating equivalent completion-handler surfaces.

Rules:

- promise/one-shot asynchronous Web operations use async/await as the canonical Swift convenience;
- JavaScript rejection/exception behavior maps to throwing Swift APIs without loss of semantics;
- duplicate completion-handler/callback alternatives may be removed instead of maintained alongside async variants;
- event/listener closures remain where they represent ongoing event semantics;
- ongoing streams may gain an independently reviewed `AsyncSequence` projection where that improves Swift usage without hiding canonical event behavior;
- Swift task cancellation maps to a real Web cancellation/abort mechanism only when the underlying API supports it.

Completion target:

- shared promise-to-async bridge semantics are explicit and tested;
- one-shot async APIs no longer carry redundant callback surface merely for compatibility with old Swift style;
- closure lifetimes are deterministic and bounded.

## M4 — Test and Browser Acceptance Platform

Goal: make tests representative of the actual package and browser runtime.

Required work:

- resolve the existing `ServiceWorkerTests` filesystem-vs-`Package.swift` mismatch;
- define focused test ownership per target/API family;
- establish reusable Wasm/browser test infrastructure;
- cover bridge conversion/error/lifetime behavior;
- cover concurrency-sensitive ownership and cancellation;
- test standards-observable behavior rather than implementation trivia;
- introduce regression tests with every corrected Web API contract.

Coverage is expected to become broad across the project, but numeric coverage percentage is not a substitute for meaningful semantic coverage.

## M5 — Core Layer Modernization

Modernize the shared layers before mass API expansion:

1. `WebFoundation`
2. `Events`
3. `DOMEvents`
4. `DOM`
5. `CSS`
6. `Web`

For every layer:

- current standards audit;
- strict-concurrency audit;
- async/lifetime audit;
- API ergonomics audit;
- source-topology and dependency-shape audit;
- focused tests;
- Wasm-size comparison;
- independent milestone conformance audit.

## M6 — Complete Modern Web API Coverage

Create and maintain a standards-backed coverage matrix for all current/future focused API targets.

Each API-family wave answers:

- what the current primary Web standard exposes;
- what SwifWeb already implements;
- what is missing, stale, incorrectly named, or semantically wrong;
- what Swift-native conveniences are useful;
- what async/await or `AsyncSequence` projection is appropriate;
- what browser compatibility/availability constraints exist;
- what tests prove the behavior;
- what Wasm/dependency cost the added surface introduces.

Work in bounded API-family waves, not one repository-wide rewrite.

Priority families include:

- URL/History/Location/Navigator/Storage;
- Fetch/Request/Response/Streams;
- WebSocket and channel messaging;
- Workers/SharedWorker/ServiceWorker;
- DOM observers;
- Clipboard/Notifications/Push;
- Canvas and rendering-adjacent APIs;
- media-related APIs;
- remaining focused Web API targets already declared by the package;
- newly standardized APIs only after standards/availability review.

"Target exists" never means "API family complete."

## M7 — Ergonomics and Swift-Native Convenience Expansion

Goal: make standards-correct APIs feel natural to Swift/iOS developers.

Preferred tools include:

- fluent modifiers returning `Self`;
- static-member shorthand;
- default arguments;
- concise argument labels;
- convenience initializers;
- strongly typed option/value wrappers;
- `ExpressibleBy*Literal` when the literal has one obvious meaning;
- result builders when a closure is truly the primary semantic body;
- variadic conveniences when they materially improve call sites;
- generic constraints only where they reduce duplication without obscuring ownership or inflating the public surface.

Convenience density is a feature, but every convenience must delegate to one canonical semantic implementation and remain structurally simple.

## M8 — Wasm Size and Structural Efficiency Program

Structural efficiency is continuous, but this milestone performs deliberate cross-project cleanup after the main architecture is modern.

Investigate with concrete size/structure evidence:

- source-file topology and consolidation where ownership/navigation benefit;
- unnecessary protocol or abstraction layers;
- dependency/target graph expansion;
- import/dependency-closure cost;
- duplicated convenience implementations;
- `@inlinable`, `@_alwaysEmitIntoClient`, and similar code-size tradeoffs;
- release optimization settings through focused Wasm-size experiments;
- dead public surface and compatibility code no longer required by the approved modernization.

Large homogeneous source files are explicitly valid when they preserve coherent ownership. Do not split files merely to satisfy one-type-per-file aesthetics.

## M9 — Documentation and Release Readiness

After the technical baseline is accepted:

- update README/examples from validated behavior;
- publish clear async/await and strict-concurrency usage examples;
- document supported Web API coverage honestly;
- document browser/runtime constraints;
- document the canonical DevContainer workflow;
- freeze release/versioning policy separately;
- run final independent whole-roadmap milestone conformance review before release claims.

## Roadmap Update Rule

Update this file only when maintainer-approved sequencing or long-term product direction changes.

Detailed implementation mechanics, temporary blockers, command logs, measurement runs, and audit evidence belong in `.artifacts/**`.

Active executable work belongs in `TASKS.md`.
