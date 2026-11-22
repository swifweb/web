# Performance Architecture

Authoritative owner for SwifWeb compile-time, source-topology, dependency-cost, and final Wasm-size constraints.

## Scope

SwifWeb is a source-heavy declarative/API framework compiled to WebAssembly. Compile time and output size are product concerns.

This owner does not prescribe micro-optimization without evidence. It defines what must be measured and which source/API patterns require performance review.

## Stable Boundary Rules

### PERF-001 — Compile time is a product metric

Clean build time and representative incremental build time are acceptance metrics for substantial source-topology, generic, builder, module, and API-surface work.

Do not accept a large compile-time regression merely because runtime behavior is correct.

### PERF-002 — Wasm size is a product metric

Track final relevant `.wasm` byte size for substantial API/dependency/runtime changes.

Prefer smaller equivalent implementations when standards behavior, ergonomics, and maintainability remain sound.

### PERF-003 — Source topology is evidence-driven

SwifWeb does not follow a one-type-per-file rule.

Large homogeneous source files are explicitly allowed and may be preferred when they reduce compiler frontend/type-check overhead. Existing precedents include large declarative catalogs such as `CSSProperties.swift` and `DOM/Elements.swift`.

Do not split a large coherent API catalog solely for navigation aesthetics.

Conversely, do not merge unrelated ownership boundaries into a god file. Source consolidation must preserve semantic ownership.

### PERF-004 — Avoid tiny-file explosion for repetitive surfaces

A broad family of tiny mechanically similar declarations should be reviewed for consolidation when file count materially increases compile overhead without improving ownership/navigation.

Measure before and after representative consolidation rather than assuming.

### PERF-005 — Ergonomics must share implementation

Convenience overloads, literals, fluent shorthands, builders, and aliases should delegate to one semantic implementation.

Avoid copy-pasted behavior per convenience form.

Prefer convenience forms that compile cheaply and do not multiply runtime code unnecessarily.

### PERF-006 — Generic and overload budgets are real

Generics, protocol conformances, overload matrices, result builders, conditional conformances, and heavily inferred expressions can have substantial compile cost.

Use them when they materially improve type safety or developer experience, but do not create abstraction/generic layers for elegance alone.

When two API designs are similarly expressive, prefer the one with lower measured compiler and Wasm cost.

### PERF-007 — Dependency/import minimality

Every dependency and broad import has compile/output cost.

The broad `Foundation` module is forbidden from the browser/Wasm production closure. A native-only guarded import is acceptable only when it remains unreachable from `wasm32` and serves a concrete native fallback need.

Use `FoundationEssentials` only for concrete required capabilities, and avoid importing it in files that do not use it.

Feature targets access shared JavaScript interop through the established `WebFoundation` boundary rather than adding duplicate bridge dependencies.

### PERF-008 — Inlining/code-emission attributes require evidence

Do not add `@inlinable`, `@_alwaysEmitIntoClient`, forced-inline attributes, or similar code-emission directives as generic "performance" cleanup.

They may increase final Wasm size. Use them only when a focused benchmark justifies the tradeoff.

### PERF-009 — Measure one variable at a time when possible

Performance experiments record:

- exact source/toolchain identity;
- canonical Swift 6.4 DevContainer identity;
- command/build mode;
- clean vs incremental state;
- elapsed compile/build time when available;
- final Wasm size;
- relevant warnings/errors;
- before/after delta.

Avoid mixing a source-topology experiment with unrelated API behavior changes when that prevents causal interpretation.

### PERF-010 — Performance must not corrupt standards semantics

Compile-time or Wasm-size wins never justify changing Web behavior, swallowing errors, collapsing value states, or removing a useful Swift convenience without a reviewed product tradeoff.

## Review Triggers

Performance review is mandatory when a change:

- adds a new dependency/target;
- adds a large overload/generic matrix;
- adds or expands a result builder;
- creates many new source files;
- splits or merges a large declarative catalog;
- adds compatibility wrappers around new async APIs;
- introduces broad Foundation functionality;
- materially expands a large API family;
- changes release/Wasm optimization settings.

## Baseline Storage

Raw benchmark logs and one-off measurements live under `.artifacts/**`.

Only durable accepted topology/performance rules are promoted here or to the relevant architecture owner.
