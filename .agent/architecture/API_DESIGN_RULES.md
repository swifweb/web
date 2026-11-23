# API Design Rules

Authoritative owner for the Swift public shape of browser API wrappers.

## Required Inputs

Before adding or materially changing a wrapper, identify the exact specification surface, existing owning target/type, direct dependencies, JavaScript runtime/lifetime behavior, compatibility impact, and focused verification evidence. Run `API_CHECKLIST.md` in planning and audit.

## Stable Boundary Rules

### API-001 — Real concept or explicit extension

A browser-facing type/member maps to a real standard concept. Project-owned conveniences are allowed only when clearly named/scoped as SwifWeb facilities and not presented as standard API.

### API-002 — Canonical semantics first

Keep the standard operation, state, and options recognizable. Implement or preserve one canonical semantic mapping before layering Swift-native builders, overloads, aliases, async/await projections, or shorthands.

"Canonical" does not require preserving every JavaScript callback-shaped calling convention as a parallel Swift API when async/await expresses the same one-shot operation more naturally.

### API-003 — Semantic Swift types

Use a shared existing type only when it represents the same Web semantics. Typed enums/structs must preserve standard raw values, extensibility needs, optionality, and unknown-value behavior.

### API-004 — Options and defaults

Option wrappers preserve field names, omission vs explicit value, defaults, and mutual constraints. Do not eagerly materialize defaults when omission has different browser behavior.

### API-005 — Async/await first for one-shot asynchronous operations

Promise-based and other one-shot asynchronous Web operations use throwing/non-throwing async Swift APIs as the preferred public convenience while preserving completion timing and failure semantics under `RUNTIME_BRIDGE.md`.

Do not maintain an equivalent completion-handler overload by default. Retain callback/listener surfaces only when callbacks are themselves the ongoing Web semantic model or compatibility has an explicit reviewed requirement.

### API-006 — Mutability and identity

Reflect whether the Web property is read-only, mutable, live, snapshot, or identity-sensitive. Do not expose a Swift stored value that can drift from a live JavaScript source.

### API-007 — Dense but cheap Swift ergonomics

Swift conveniences are an intentional product feature. Fluent modifiers, literal/static-member shorthand, default arguments, convenience initializers, variadics, typed options, and builders are encouraged when they make the API natural to Swift/iOS developers.

Every convenience delegates to one canonical semantic implementation, must not create new Web semantics, and is reviewed for Wasm-size, dependency-shape, and structural-efficiency impact under `PERFORMANCE.md`. Do not rename a standard concept into unrelated framework vocabulary solely for fluency.

### API-008 — Documentation and availability truth

Document the standard reference, significant constraints, runtime availability, and deliberate incompleteness. Do not claim target/type existence as full API coverage.

### API-009 — AsyncSequence only for real ongoing streams

An ongoing event/source may gain an `AsyncSequence` projection when buffering, cancellation, detach identity, producer lifetime, and error/completion semantics are explicitly defined. Do not use a one-shot async function to model a long-lived event stream.

### API-010 — API surface has a performance budget

Public convenience density is valuable, but overload/generic/result-builder expansion is not free. Prefer the smallest implementation machinery that preserves excellent call sites, and review substantial surface expansions for Wasm-size, dependency-shape, and structural-efficiency impact under `PERFORMANCE.md`.

## Compliance

A new or materially changed public wrapper cannot pass review until `API_CHECKLIST.md` has concrete evidence for each applicable item and all affected owner IDs remain satisfied.

## Related Owners

- `SPEC_ALIGNMENT.md` — normative behavior/naming evidence
- `MODULES.md` — placement/dependencies
- `RUNTIME_BRIDGE.md` — runtime mapping
