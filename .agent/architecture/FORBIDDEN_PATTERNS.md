# Forbidden Patterns

Authoritative owner for acceptance-blocking patterns across SwifWeb changes.

## Stable Boundary Rules

### FORBID-001 — Invented browser semantics

Reject a browser-facing API that has no standards evidence or assigns project-specific behavior to a standard identity.

### FORBID-002 — Canonical behavior replacement

Reject Swift sugar that removes, hides, or changes the canonical operation, defaults, failure, ordering, identity, or side effects.

### FORBID-003 — Duplicate concept authority

Reject duplicate Web models, mutable state owners, or architecture rule owners across targets/docs when one semantic owner should exist.

### FORBID-004 — Unjustified target coupling

Reject a new dependency/re-export used only for convenience, umbrella access, or diagram symmetry without a concrete semantic/API need.

### FORBID-005 — Competing bridge infrastructure

Reject independent JavaScriptKit dependency paths or feature-local copies of shared conversion/lifetime/error policy. API-specific JS calls through `WebFoundation` remain valid under `FOUNDATION-004`.

### FORBID-006 — Lost failures or value states

Reject swallowed exceptions/rejections, false success on absent browser globals, and accidental collapse of missing/`undefined`/`null`/conversion-failure states.

### FORBID-007 — Unbounded closure/listener lifetime

Reject retained `JSClosure`/listener collections with no usable cleanup strategy, mismatched detach identity, or avoidable capture cycles.

### FORBID-008 — False implementation claims

Reject docs/reviews that describe planned, partial, native-inert, or unverified behavior as currently complete standards support.

### FORBID-009 — Broad Foundation dependency in the browser/Wasm path

Reject new or retained browser/Wasm production `import Foundation` / `Foundation.*` use after the owning migration slice has a viable standards-correct replacement. A concretely justified native-only guard that is unreachable from `wasm32` is outside this Wasm-path prohibition. `FoundationEssentials` remains allowed under `FOUNDATION-006`.

### FORBID-010 — Duplicate one-shot async API surface

Reject adding or preserving equivalent completion-handler/callback overloads beside a canonical async/await API without a concrete compatibility or semantic reason.

This does not prohibit event/listener callbacks, builders, state observation, or synchronous transforms where closures are the actual model.

### FORBID-011 — Concurrency escape hatch as migration strategy

Reject project-owned `@unchecked Sendable`, `nonisolated(unsafe)`, unsafe continuations, detached-task workarounds, or equivalent mechanisms added merely to silence Swift 6 diagnostics. Any retained escape hatch requires explicit boundary proof under `CONCURRENCY.md`.

### FORBID-012 — Unsupported structural or Wasm-size regression

Reject substantial target/dependency, source-file topology, overload/generic matrix, result-builder, or compatibility-surface expansion when required Wasm-size/dependency/topology evidence under `PERFORMANCE.md` is absent.

## Enforcement

Any applicable forbidden pattern blocks patch acceptance. The review must cite the exact pattern and affected owner evidence; this document is not a substitute for inspecting the concrete code and Web semantics.

## Related Owners

Use `ARCH_INDEX.md` to route from a forbidden finding to the exact semantic, module, API, event, DOM, CSS, foundation, or runtime owner that defines the required correction.
