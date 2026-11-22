# SwifWeb Product Identity

Stable authority for repository, package, product, module, and public naming.

## Canonical Identity

- Project/framework brand: `SwifWeb`.
- SwiftPM package name: `web`.
- Public Swift library products/modules are focused identities declared by `Package.swift`, including core products such as `WebFoundation`, `Events`, `DOMEvents`, `DOM`, `CSS`, and `Web`, plus focused Web API modules.
- Do not invent a single umbrella module named `SwifWeb` unless the maintainer explicitly approves and `Package.swift` implements it.
- Product/module availability is an implementation fact only when present in current `Package.swift` and source.

## Naming Semantics

- Preserve canonical Web-platform names and acronyms when they identify a real browser concept.
- Swift casing/labels may improve ergonomics without renaming the underlying Web concept into project-local vocabulary.
- Exact external JavaScript/HTML/CSS/header/serialization strings remain canonical at the boundary.
- SwifWeb-owned application concepts in `Web` must be named as framework facilities, not browser standards.

## Repository Portability

Stable documentation must not encode machine-local absolute checkout paths as project identity. Local paths, worktrees, tool context IDs, and temporary sibling repositories belong in `.artifacts/**`.

## Ownership Boundary

This file owns naming identity only. Technical architecture, module ownership, standards alignment, bridge behavior, and support claims remain owned by `ARCH_INDEX.md` and the relevant `.agent/architecture/*.md` owner.
