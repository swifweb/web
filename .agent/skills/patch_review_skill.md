# Patch Review Skill

Focused procedure for executing the stable review contract in `../PATCH_REVIEW_RULES.md` against a concrete SwifWeb patch or change set.

This skill is procedural guidance, not architecture or review-policy authority. `PATCH_REVIEW_RULES.md`, `ARCH_INDEX.md`, and the selected architecture owners win on conflicts.

## Procedure

1. **Route** - select the primary architecture owner through `ARCH_INDEX.md`; add only necessary supporting owners.
2. **Scope/Git** - compare against the pre-work status; changed paths match approved scope and unrelated user work is untouched.
3. **Intent** - inspect actual diff and direct callers; confirm the patch delivers requested behavior rather than only compiling.
4. **Standards** - for browser-facing work, verify current primary Web-standard semantics, names/defaults/errors/identity, and honest support claims when material.
5. **Architecture** - verify affected IDs still have one owner; target ownership/dependencies and canonical-vs-ergonomic boundaries remain valid.
6. **Bridge/lifetime** - when relevant, inspect JavaScript value states, receiver identity, promise/callback completion, closure/listener cleanup, and wasm/native truth.
7. **Focused domain** - apply event, DOM, CSS, or application-owner hazards only when the patch touches that domain.
8. **Verification** - follow `VALIDATION_RULES.md`; run the smallest meaningful manifest/build/test/browser/runtime/rendered-output/link check proportional to risk.
9. **Docs** - use `documentation_sync_skill.md` only for durable knowledge actually changed.
10. **Final state** - inspect exact diff/status and `git diff --check` equivalent, then record findings with relevant architecture IDs/owners.

Any applicable `FORBID-*` pattern blocks acceptance. Do not review hypothetical subsystems outside the patch.
