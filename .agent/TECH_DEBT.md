# Technical Debt

Verified, stable current debt only. Do not record speculative improvements, missing future APIs, transient failures, or duplicate active tasks.

## SWIFT6-001 — Remaining unchecked Sendable browser-state owners

- **Status:** VERIFIED / OPEN
- **Evidence:** project source currently contains project-owned @unchecked Sendable only on History, Navigator, and Location. LocalStorage and SessionStorage were migrated to truthful @MainActor ownership in the accepted M1 Storage MainActor Ownership 01 slice.
- **Risk:** the three remaining conformances bypass Swift 6 transfer checking while those types own mutable browser state, JS values, and InnerStateChangeable/state machinery.
- **Resolution:** audit each owner under architecture/CONCURRENCY.md; replace unchecked transfer claims with truthful actor/global-actor/value ownership or retain only if an explicit boundary proof demonstrates unavoidable safety.
- **Owner:** architecture/CONCURRENCY.md
- **Roadmap:** M1

## SWIFT6-002 — Localization global singleton mutable state

- **Status:** VERIFIED / OPEN
- **Evidence:** exact-file Swift 6.4 strict-concurrency validation of Sources/Web/Localization/Localization.swift fails in both native and WASI lanes at the unchanged file-level `private var localization = Localization()` with the `MutableGlobalVariable` diagnostic. The FOUND-002 replacement expression itself passes bounded native/WASI validation, so the blocker is the pre-existing singleton ownership rather than the Foundation compatibility repair.
- **Risk:** once validation reaches target Web, the current global mutable singleton can block strict Swift 6.4 compilation and its execution ownership remains implicit.
- **Resolution:** audit Localization singleton ownership under architecture/CONCURRENCY.md and replace the unisolated mutable global with truthful actor/global-actor or otherwise proven ownership without forcing worker-capable code onto an incorrect actor.
- **Owner:** architecture/CONCURRENCY.md
- **Roadmap:** M1

## FORM-001 — URL-form encoded opening-bracket key round-trip asymmetry

- **Status:** VERIFIED / OPEN
- **Evidence:** the accepted serializer percent-encodes literal opening brackets inside encoded key components, while both the historical and current parser percent-decode the complete key before applying `[` bracket grammar. The verified case `outer[a%5Bb]=v` therefore becomes `outer[a[b]` and throws `malformedKey`; historical-reference and current-candidate validation agree.
- **Risk:** some serializer-emitted keys containing a literal opening bracket cannot round-trip through the parser even though serialization succeeds, creating a stable URL-form correctness asymmetry.
- **Resolution:** define the intended encoded-key grammar and compatibility contract, then test whether parsing should preserve encoded delimiters until component boundaries are known or serialization should constrain/escape such keys differently. Preserve established nested-key behavior and add regression coverage with the eventual Web test-platform work.
- **Owner:** Sources/Web/URLEncodedForm
- **Roadmap:** UNASSIGNED — separate URL-form correctness follow-up after FOUND-002

## TEST-001 — ServiceWorker tests exist but are not declared by Package.swift

- **Status:** VERIFIED / OPEN
- **Evidence:** Tests/ServiceWorkerTests/ServiceWorkerTests.swift and XCTestManifests.swift exist, while current Package.swift declares only the WebTests test target.
- **Risk:** test source can silently stop participating in normal SwiftPM validation, creating false confidence about ServiceWorker coverage.
- **Resolution:** audit history/current intent, then restore/migrate/replace or explicitly retire the tests with evidence; ensure manifest and filesystem topology agree.
- **Owner:** architecture/MODULES.md
- **Roadmap:** M4

## Entry Requirements

Each future entry must contain:

- status;
- exact current source/manifest/test evidence;
- concrete risk or maintenance cost;
- bounded resolution path;
- owning architecture chunk when applicable.

Keep unresolved choices in OPEN_DECISIONS.md, future ideas in TODO.md, active execution in TASKS.md, and transient findings in .artifacts/**.
