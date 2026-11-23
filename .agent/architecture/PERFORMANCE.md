# Performance Architecture

Authoritative owner for SwifWeb Wasm-size, source-topology, dependency-cost, and structural-efficiency constraints.

## Scope

SwifWeb is a source-heavy declarative/API framework compiled to WebAssembly. Final output size, dependency shape, and maintainable source structure are product concerns.

This owner does not prescribe speculative micro-optimization. It defines which structural/API patterns require review and what concrete evidence is relevant.

## Stable Boundary Rules

### PERF-001 — Wasm size is a product metric

Track final relevant `.wasm` byte size for substantial API/dependency/runtime changes.

Prefer smaller equivalent implementations when standards behavior, ergonomics, and maintainability remain sound.

### PERF-002 — Source topology is evidence-driven

SwifWeb does not follow a one-type-per-file rule.

Large homogeneous source files are explicitly allowed when they preserve coherent ownership and practical navigation. Existing precedents include large declarative catalogs such as `CSSProperties.swift` and `DOM/Elements.swift`.

Do not split a large coherent API catalog solely for navigation aesthetics.

Conversely, do not merge unrelated ownership boundaries into a god file. Source consolidation must preserve semantic ownership.

### PERF-003 — Avoid tiny-file explosion for repetitive surfaces

A broad family of tiny mechanically similar declarations should be reviewed for consolidation when fragmentation adds maintenance/navigation cost without improving ownership.

Do not normalize file topology mechanically. Prefer the structure that best preserves coherent ownership and understandable maintenance boundaries.

### PERF-004 — Ergonomics must share implementation

Convenience overloads, literals, fluent shorthands, builders, and aliases should delegate to one semantic implementation.

Avoid copy-pasted behavior per convenience form.

Prefer convenience forms that remain structurally simple and do not multiply runtime code unnecessarily.

### PERF-005 — Generic and overload budgets are real

Generics, protocol conformances, overload matrices, result builders, conditional conformances, and heavily inferred expressions can create substantial implementation and maintenance complexity.

Use them when they materially improve type safety or developer experience, but do not create abstraction/generic layers for elegance alone.

When two API designs are similarly expressive, prefer the one with the smaller, clearer surface and simpler ownership model.

### PERF-006 — Dependency/import minimality

Every dependency and broad import can expand the production closure and final output.

The broad `Foundation` module is forbidden from the browser/Wasm production closure. A native-only guarded import is acceptable only when it remains unreachable from `wasm32` and serves a concrete native fallback need.

Use `FoundationEssentials` only for concrete required capabilities, and avoid importing it in files that do not use it.

Feature targets access shared JavaScript interop through the established `WebFoundation` boundary rather than adding duplicate bridge dependencies.

### PERF-007 — Inlining/code-emission attributes require evidence

Do not add `@inlinable`, `@_alwaysEmitIntoClient`, forced-inline attributes, or similar code-emission directives as generic "performance" cleanup.

They may increase final Wasm size. Use them only when focused size/runtime evidence justifies the tradeoff.

### PERF-008 — Change one structural variable at a time when possible

Wasm-size and structural experiments record:

- exact source/toolchain identity;
- canonical Swift 6.4 DevContainer identity;
- command/build mode;
- final Wasm size when relevant;
- source-file/topology delta when relevant;
- dependency/target graph delta when relevant;
- relevant warnings/errors;
- before/after delta for the measured artifact or structure.

Avoid mixing a source-topology experiment with unrelated API behavior changes when that prevents causal interpretation.

### PERF-009 — Performance must not corrupt standards semantics

Wasm-size or structural-efficiency wins never justify changing Web behavior, swallowing errors, collapsing value states, or removing a useful Swift convenience without a reviewed product tradeoff.

### PERF-010 — Avoid speculative optimization work

Do not open optimization work solely because an implementation looks theoretically expensive.

Require a concrete product concern such as material Wasm-size growth, unnecessary dependency expansion, duplicated runtime code, or a clearly harmful maintenance structure before changing architecture for performance reasons.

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

Raw size/structure experiment logs and one-off measurements live under `.artifacts/**`.

Only durable accepted topology/performance rules are promoted here or to the relevant architecture owner.
