# Development Phases

SwifWeb-specific mechanics for the mandatory `PLAN -> IMPLEMENT -> AUDIT` cycle.

High-level workflow authority lives in `WORKFLOW.md`; coordinator/executor roles and independent review gates live in `DEVELOPMENT_ORCHESTRATION.md`; non-trivial iterative research/plans/tasks/reports are externalized according to `ARTIFACTS_WORKFLOW.md`.

## PLAN

No production/test/package/stable-governance mutation in this phase except the documentation-governance files explicitly being planned. For non-trivial work, planning may create/update transient research/plan/audit artifacts authorized by `ARTIFACTS_WORKFLOW.md`.

Required outputs as applicable:

- exact files/targets to edit;
- primary architecture owner and relevant architecture IDs;
- supporting owners only when genuinely needed;
- current `Package.swift` ownership/dependency facts;
- analogous current SwifWeb implementations and concrete patterns worth reusing;
- current primary Web-standard evidence when public browser semantics/naming/defaults/errors are material;
- public/API compatibility impact;
- Swift 6.4 isolation, Sendable, task, cancellation, and actor-boundary impact when relevant;
- JavaScript value/object/closure/promise/callback/event lifetime and receiver impact;
- async/await vs ongoing-listener surface decision when asynchronous behavior changes;
- Wasm-size/dependency/source-topology impact when `PERFORMANCE.md` is triggered;
- broad-Foundation dependency impact;
- wasm/native behavior impact;
- allowed/forbidden mutation paths;
- validation/browser/runtime evidence strategy;
- documentation synchronization targets;
- stop conditions;
- confirmation that no new engineering approach is introduced, or a separate proposal awaiting explicit maintainer approval.

Blocking conditions:

- unresolved owner/architecture conflict;
- uncertain target/module ownership that affects design;
- material Web-standard behavior guessed from memory rather than verified;
- hidden lifetime/identity/error semantics;
- unresolved Swift 6.4 isolation/Sendable/cancellation ownership;
- a duplicate one-shot completion-handler surface with no explicit compatibility reason;
- a performance-triggering structural change with no size/structure evidence strategy;
- new broad-Foundation dependency;
- speculative cross-API abstraction without a real reuse/ownership need;
- a new engineering approach without explicit approval;
- validation that proves only compilation when browser-observable semantics are at issue.

## IMPLEMENT

Rules:

- implement approved scope only;
- preserve canonical Web semantics before adding Swift convenience;
- keep shared JavaScript interop policy in its existing owner;
- preserve exact external names/strings at Web boundaries;
- keep lifetime/identity/receiver/error behavior explicit;
- keep strict-concurrency ownership truthful; do not introduce unchecked/unsafe escape hatches as diagnostic suppression;
- use async/await for one-shot asynchronous projection rather than adding redundant completion-handler alternatives;
- keep production source free of broad `Foundation` dependencies;
- preserve Wasm-size/structural evidence discipline for performance-triggering changes;
- keep wasm/native behavior truthful;
- do not silently broaden target dependencies or exports;
- do not introduce a new engineering approach without explicit approval;
- avoid broad unrelated refactors and cosmetic churn.

If a material plan premise fails, stop the affected mutation path and return to PLAN.

## AUDIT

Mandatory checks before closure, as applicable:

1. **Scope / Git**
   - changed paths match approved scope;
   - unrelated user work is preserved;
   - final diff and Git status are inspected.

2. **Architecture Ownership**
   - relevant IDs/owners are satisfied;
   - no duplicate authority or target ownership is introduced.

3. **Web Semantics**
   - names, defaults, errors, ordering, identity, availability, and observable behavior match the applicable standard or explicit SwifWeb-owned application contract.

4. **Bridge / Lifetime**
   - JavaScript object/value/closure/promise/callback/event lifetime, cleanup, receiver, undefined/null, rejection/exception, and identity semantics are correct where relevant.

5. **Concurrency / Async Surface**
   - Swift 6.4 isolation, Sendable, task lifetime, and cancellation semantics match `CONCURRENCY.md`;
   - one-shot asynchronous APIs are async/await-first and ongoing listener semantics are not mis-modeled.

6. **Foundation / Performance**
   - production code remains free of broad `Foundation` dependencies;
   - triggered Wasm-size/dependency/source-topology evidence satisfies `PERFORMANCE.md`.

7. **Module / Package**
   - dependency/export changes match `Package.swift` ownership rules.

8. **Runtime Truth**
   - wasm/browser vs native behavior is not overclaimed;
   - required browser/runtime evidence actually ran when source inspection is insufficient.

9. **Validation**
   - `VALIDATION_RULES.md` gates appropriate to the task pass;
   - green build/tests are treated as evidence, not architecture proof.

10. **Documentation Sync**
   - only affected durable owners are updated.

11. **Traceability**
   - formal findings reference the relevant architecture IDs/owners when applicable.
