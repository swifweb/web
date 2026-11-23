# Patch Review Rules

Every non-trivial implementation patch must pass architecture-contract review.

Formal review findings should cite the relevant SwifWeb architecture IDs when applicable.

## Review Pipeline

1. **Scope Validation**
   - patch touches only intended files;
   - no unrelated formatting/refactors;
   - unrelated user work remains untouched.

2. **Architecture / Ownership Validation**
   - select the primary owner through `ARCH_INDEX.md`;
   - verify architecture-ID contracts and natural target/module ownership;
   - verify no duplicate authority or convenience-only cross-target dependency is introduced.

3. **Web Semantics Validation**
   - check relevant `SPEC-*`, `API-*`, DOM/event/CSS or application-owner rules;
   - verify canonical names, defaults, errors, ordering, identity, availability, and compatibility;
   - Swift ergonomics must remain additive.

4. **Bridge / Lifetime Validation**
   - for JavaScript interop, check `FOUNDATION-*` and/or `BRIDGE-*` as routed;
   - verify value/object/closure/promise/callback/event lifetime, receiver, cleanup, rejection/exception, undefined/null, and identity semantics.

5. **Swift 6.4 / Async Validation**
   - check `CONC-*` when isolation, Sendable, tasks, cancellation, or async surface changes;
   - reject unchecked/unsafe concurrency escape hatches without explicit boundary proof;
   - reject duplicate one-shot completion-handler alternatives beside canonical async/await APIs without a concrete compatibility reason.

6. **Foundation / Performance Validation**
   - production source remains free of broad `Foundation` / `Foundation.*` dependencies;
   - check `PERF-*` for source topology, target/dependency, generic/overload, builder, or material API-surface changes;
   - required Wasm-size/dependency/topology evidence is present for performance-triggering work.

7. **Event / DOM / CSS Validation**
   - check only the impacted focused owner;
   - verify listener identity/options/removal, DOM ownership/mutation, or CSS serialization/composition as applicable.

8. **Package / Runtime Validation**
   - verify target dependency/export changes against `Package.swift`;
   - verify wasm/browser and native behavior are not conflated;
   - run the smallest meaningful validation and expand according to risk.

9. **Documentation Synchronization**
   - update only affected stable owners/navigation/task/debt/decision state.

10. **Traceability**
   - findings identify the relevant owner/IDs;
   - executor reports/builds/tests are evidence, not the review verdict.

## Migration / Correction Minimality

Migration and diagnostic-reduction patches must not include unrelated style refactors.

Reject:

- whitespace-only source churn unrelated to the approved change;
- broad renaming/reordering not needed by the task;
- single-use helper extraction performed only to make a patch look cleaner;
- removal of still-valid source comments;
- convenience abstractions that obscure the canonical Web operation;
- package dependency changes made solely to avoid a small local implementation;
- one-type-per-file splitting or broad file consolidation performed without semantic ownership and structural evidence;
- completion-handler compatibility layers added beside async/await with no explicit compatibility requirement.

## Rejection Triggers

Reject a patch if it introduces or leaves unresolved:

- Web-semantic drift;
- duplicate architecture authority;
- wrong module/target ownership;
- hidden JavaScript lifetime/identity/receiver/error behavior;
- event listener removal/identity defects;
- incorrect DOM/CSS serialization or observable behavior;
- wasm/native truth mismatch;
- Swift 6.4 strict-concurrency ownership defects or unjustified unchecked/unsafe escape hatches;
- broad `Foundation` production dependency;
- redundant one-shot async callback/completion surface;
- required Wasm-size/dependency/topology evidence missing for a `PERF-*` trigger;
- unapproved new architecture/engineering approach;
- insufficient validation for the changed observable behavior;
- unsynchronized durable docs when a durable fact actually changed;
- unrelated cosmetic/refactor scope.
