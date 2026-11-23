# Style Guidelines

Canonical Swift/source style for SwifWeb production and test code.

These conventions apply inside architecture boundaries. Web standards, ownership, concurrency, and performance owners remain authoritative when a style preference conflicts with behavior.

## Design Character

SwifWeb should feel natural to an experienced Swift/iOS developer while keeping the underlying Web concept recognizable.

The preferred source style is:

- concrete rather than framework-theoretical;
- fluent where fluency improves call sites;
- strongly typed without gratuitous generic machinery;
- shorthand-friendly;
- standards-transparent;
- async/await-first for one-shot asynchronous work;
- explicit about ownership/lifetime;
- performance-aware at source-topology and API-surface level.

Do not "modernize" away established concise SwifWeb ergonomics merely to resemble a generic server-side Swift package.

## Naming

- Types/protocols use UpperCamelCase.
- Properties, methods, parameters, locals, and enum cases use lowerCamelCase.
- Preserve canonical Web terminology and acronyms when they identify real platform concepts.
- Preserve exact external JavaScript/HTML/CSS/header/serialization strings at the boundary.
- Project-owned Swift identifiers should prefer the shortest semantic spelling that remains unambiguous.
- Avoid generic buckets such as `Manager`, `Helper`, `Utils`, `Factory`, `Repository`, `Service`, `Data`, or `Model` when a concrete Web/domain role is clearer. These words are not banned when they name a real role.
- Do not translate a Web concept into unrelated framework vocabulary merely to sound "Swiftier."

## Swift-Native Ergonomics

Convenience is a core SwifWeb feature, not accidental sugar.

Prefer established Swift-native call-site patterns when they remain semantically exact and performance-conscious:

- fluent methods returning `Self`;
- `@discardableResult` for intentional modifier-style APIs;
- static-member shorthand such as `.foo`;
- concise first arguments and labels where the meaning is obvious;
- default arguments for canonical common defaults;
- convenience initializers;
- variadic forms when the common call site is materially clearer;
- `ExpressibleBy*Literal` when one literal has one obvious semantic interpretation;
- result builders when the closure is the primary semantic body;
- typed option/value wrappers;
- small overloads for common Swift value types where they avoid caller boilerplate.

A convenience should normally be a thin projection over one canonical implementation. Do not duplicate browser behavior across every shorthand overload.

### Example shape

Prefer call sites that read like ordinary Swift:

```swift
Div {
    H1("Hello")
    Button("Save")
        .disabled(isSaving)
}

try await fetch(request)

element
    .id("profile")
    .class("card")
```

over ceremony that exposes bridge mechanics or unnecessary framework nouns.

Examples are style illustrations, not claims that every shown spelling already exists.

## Async/Await and Closures

For promise-based or one-shot asynchronous Web operations:

- async/await is the canonical Swift convenience;
- throwing async APIs preserve JavaScript rejection/exception semantics;
- do not keep a parallel completion-handler overload merely because older Swift APIs traditionally used callbacks;
- remove obsolete duplicate callback alternatives during reviewed migration when compatibility policy allows it.

Closures remain appropriate where they are the semantic model:

- event/listener registration;
- result builders;
- state observation;
- synchronous map/filter/transform/configuration;
- narrowly scoped lifecycle hooks.

Do not replace an ongoing event stream with a fake one-shot async function. A deliberate `AsyncSequence` projection may coexist with or eventually supersede a listener convenience only after event buffering/cancellation/detach semantics are designed.

## Strict Concurrency

Follow `architecture/CONCURRENCY.md`.

Style defaults:

- prefer immutable value semantics where they fit;
- prefer structured concurrency;
- isolate mutable browser-owned state at its real owner;
- use `@MainActor` only for actual browser-main-context ownership;
- do not spread `@unchecked Sendable`, `nonisolated(unsafe)`, detached tasks, locks, or unsafe continuations to quiet the compiler;
- closure/task/listener lifetime remains explicit even when code is actor-isolated.

## Foundation Policy

Production SwifWeb code must not import or qualify the broad `Foundation` module.

Use `FoundationEssentials` only when a concrete type/algorithm is required, and omit even that import when the file does not need it.

Prefer small standards-correct project implementations over pulling broad Foundation behavior into Wasm when the required operation is simple and measurement supports the replacement.

## Ownership and Abstraction

- Give mutable state and behavior one natural semantic owner.
- Prefer a concrete implementation before a protocol/factory/repository/service abstraction.
- Introduce a protocol for a real polymorphic/public boundary, not solely to make a test mockable.
- Reuse a shared type only when semantics are actually the same.
- Keep JavaScript bridge policy centralized in `WebFoundation`; feature APIs remain in their natural target.
- Keep canonical browser behavior available and recognizable beneath convenience layers.

## Source Topology

SwifWeb does **not** use a one-type-per-file rule.

Source layout should preserve coherent ownership, practical navigation, and maintainable API families.

- Keep large homogeneous declaration/API catalogs together when that improves semantic navigation and avoids needless fragmentation.
- Existing examples such as `CSSProperties.swift` and `DOM/Elements.swift` are valid precedent.
- Do not split a coherent 10k+ line generated-like/declarative catalog merely because a generic Swift style guide prefers small files.
- Review families of tiny near-identical files for consolidation when fragmentation does not improve ownership or navigation.
- Do not merge unrelated semantic owners solely to reduce file count.
- A source topology change follows `architecture/PERFORMANCE.md` when it materially changes ownership, dependency shape, or Wasm output.

## Generic / Builder Discipline

Swift generics and result builders are valuable UX tools but can be expensive to type-check.

- Use constrained generics where they remove meaningful duplication or enable genuinely better Swift API.
- Avoid protocol towers and generic wrappers used only for architectural symmetry.
- Avoid combinatorial overload matrices when a smaller type-safe surface gives the same call-site quality.
- Keep builder expressions simple enough for predictable type checking.
- Prefer moving grammar/role distinctions into member names rather than nested labeled closure punctuation when the closure is the primary body.
- Do not add `@inlinable` or code-emission attributes without measured justification.

## Public API Shape

- The canonical Web operation remains recognizable.
- Swift shorthands may be numerous when they are cheap projections over that canonical implementation.
- Preserve Web omission/default/undefined/null distinctions.
- Prefer typed values/options when they improve correctness without hiding extensibility.
- Use the least access level real consumers need.
- Do not expose JavaScriptKit implementation detail when a stable Swift wrapper already owns the concept.

## Control Flow and Errors

- Prefer direct, scan-friendly code.
- Use early `guard` exits when they clarify the main path.
- Do not swallow JavaScript exceptions/rejections.
- Avoid force unwraps at fallible Web boundaries unless the invariant is immediate and proven.
- Keep derived values derived rather than duplicated mutable state.
- Preserve the correct JavaScript receiver/`this` identity.

## Comments and Documentation

- Comments explain non-obvious Web semantics, ownership, lifetime, compiler workarounds, compatibility, size/structure tradeoffs, or deliberate source topology.
- Do not narrate obvious syntax.
- Keep historical migration diaries out of source comments.
- Public Web wrappers should reference the current primary specification when practical; MDN may supplement developer-facing explanation.
- Never claim complete support from the existence of a type or target.

## Tests

- Design the production semantic owner/API first; tests verify it afterward.
- Prefer high-value semantic tests over trivial getter/setter or Codable matrices.
- Browser-observable behavior requires Wasm/browser evidence where native compilation cannot prove it.
- Concurrency tests should use deterministic synchronization/cancellation rather than arbitrary sleeps.
- Do not distort production architecture solely to make testing easier.

## Formatting and Change Hygiene

- Preserve surrounding indentation/organization in focused edits unless the task explicitly includes style migration.
- Avoid unrelated whitespace, reorder, rename, or comment churn.
- Group coherent declarations with `// MARK:` when it improves navigation in intentionally large files.
- Do not create files/types/extensions merely to satisfy aesthetic symmetry.
- Generated or unreviewed code is not maintainer-style authority.
