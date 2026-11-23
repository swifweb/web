# API Checklist

Operational planning and review gate for new or materially changed browser API wrappers. This checklist derives from the owning IDs and does not override them.

## Standards and Surface

- [ ] Exact primary specification section is recorded; MDN is supplementary where useful (`SPEC-001`).
- [ ] Observable defaults, states, ordering, errors, side effects, identity, and serialization are preserved (`SPEC-002`).
- [ ] Web concept and boundary names remain recognizable and exact where required (`SPEC-003`, `API-002`).
- [ ] Partial support and runtime restrictions are documented honestly (`SPEC-004`, `API-008`).

## Ownership and Dependencies

- [ ] Existing owning target/type was searched before creating a model (`MODULE-002`).
- [ ] `Package.swift` placement and each new dependency have a concrete need (`MODULE-001`, `MODULE-003`).
- [ ] Shared interop vs feature-specific bridge behavior follows `FOUNDATION-003`–`FOUNDATION-005`.
- [ ] Production implementation introduces no broad `Foundation` / `Foundation.*` dependency (`FOUNDATION-006`).
- [ ] No duplicate or merely-similar cross-target type was introduced.

## API and Runtime

- [ ] Canonical wrapper behavior exists before optional ergonomics (`API-002`, `API-007`).
- [ ] Types/options preserve raw values, omission/defaults, optionality, mutability, and unknown cases (`API-003`, `API-004`, `API-006`).
- [ ] `undefined`, `null`, conversion failure, object identity, and method receiver are handled intentionally (`BRIDGE-001`, `BRIDGE-002`).
- [ ] One-shot promise/asynchronous operations use an async/await-first Swift projection and preserve rejection/error semantics (`API-005`, `BRIDGE-004`).
- [ ] No duplicate completion-handler alternative exists without explicit compatibility/semantic justification (`FORBID-010`).
- [ ] Every retained callback/closure/listener is part of the actual ongoing semantic model and has a clear owner/release path (`BRIDGE-003`, `BRIDGE-005`).
- [ ] Swift 6.4 isolation, Sendable, task lifetime, and cancellation are truthful (`CONC-001`–`CONC-008`).
- [ ] Wasm and native behavior are honest and verified (`BRIDGE-007`).

## Performance

- [ ] Convenience overloads/builders/literals delegate to one canonical implementation (`API-007`, `PERF-004`).
- [ ] Generic/overload/result-builder/source-file expansion remains structurally justified and maintainable (`PERF-002`–`PERF-005`).
- [ ] Required final Wasm-size/dependency/topology evidence exists for material surface/structure changes (`PERF-001`, `PERF-006`, `PERF-008`).

## Verification and Delivery

- [ ] Direct callers, compatibility impact, and focused tests/runtime checks were inspected.
- [ ] Relevant public docs contain a standard reference and constraints.
- [ ] Actual diff, stable-doc synchronization, and final Git scope pass the patch review skill.
