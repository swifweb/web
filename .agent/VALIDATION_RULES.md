# Validation Rules

SwifWeb-specific validation rules for agent work.

## 1. General Hygiene

Every task must inspect repository status before and after mutation and review the complete task diff.

Preferred shell checks when available:

```bash
git status --short --untracked-files=all
git diff --check
```

Equivalent trusted repository tools are acceptable.

Rules:

- preserve unrelated staged/unstaged/untracked user work;
- do not claim a command or browser/runtime check passed unless it actually ran;
- docs-only tasks do not edit Swift production/tests/package/project files unless explicitly approved;
- `.artifacts/**` may contain transient planning/evidence/handoff files but must remain ignored and must never be staged/committed.

## 2. Canonical Execution Environment

SwifWeb is built and validated through the project Web DevContainer, not directly with host macOS Swift/Xcode.

Rules:

- `swiftstream/web-dev:noble` is the current canonical Web development image family supplied by Swift Stream IDE;
- Swift 6.4 is the primary SwifWeb development/migration toolchain;
- the DevContainer installs the selected Linux Swift toolchain and WebAssembly SDK from its generated environment contract;
- host macOS `swift`, Xcode toolchains, or host-native builds may be useful only for unrelated static inspection and must not be reported as SwifWeb build/runtime acceptance;
- before a migration/build wave, verify the generated `.devcontainer/**` contract is current with the IDE Web generator rather than hand-maintaining a stale toolchain URL/settings snapshot;
- when the coordinator cannot run Docker/DevContainer commands directly, delegate only the exact execution gap through a focused Codex/Luna task artifact and independently review all source/Git/static evidence through the coordinator tool surface;
- browser/Wasm acceptance must run from the DevContainer toolchain/SDK environment intended for the project;
- every execution report records the actual `swift --version` and enough SDK/image identity to prove the intended Swift 6.4 environment was used.

## 3. Governance / Documentation Validation

When closing a governance workflow change, verify at minimum that these stable owners exist:

```text
AGENTS.md
.agent/SYSTEM_RULES.md
.agent/PRODUCT_IDENTITY.md
.agent/ROADMAP.md
.agent/ARCH_INDEX.md
.agent/WORKFLOW.md
.agent/DEVELOPMENT_PHASES.md
.agent/DEVELOPMENT_ORCHESTRATION.md
.agent/PARALLEL_DEVELOPMENT.md
.agent/ARTIFACTS_WORKFLOW.md
.agent/COMMIT_RULES.md
.agent/CONTEXT_LOADING_RULES.md
.agent/CONTEXT_BUDGET.md
.agent/PUBLIC_CONTENT_IDEAS.md
.agent/SOURCE_MAP.md
.agent/TASKS.md
.agent/TODO.md
.agent/TECH_DEBT.md
.agent/VALIDATION_RULES.md
.agent/PATCH_REVIEW_RULES.md
.agent/architecture/CONCURRENCY.md
.agent/architecture/PERFORMANCE.md
.agent/SKILL_INDEX.md
.agent/TEMPLATE_INDEX.md
```

Also audit:

- no Swift source/test/package/project diff unless explicitly in scope;
- `.artifacts/**` is ignored and not staged/tracked;
- no stale references to removed governance owners;
- root `AGENTS.md` remains routing-focused rather than duplicating focused owners;
- operational docs do not inflate the architecture context budget;
- public-content shards remain lazy;
- existing SwifWeb architecture IDs/owners and project-specific backlog/debt/decision state were not accidentally rewritten.

## 4. Source-Task Validation

For Swift/source/package work, begin with the smallest focused check that can prove/reject the change, then expand according to scope/risk.

Common package checks when applicable:

```bash
swift package dump-package
swift build
swift test
swift test --filter <focused-test>
```

Use only commands that fit the current package/toolchain/environment; record actual invocation and result.

Browser/Web-specific rules:

- browser-facing semantic changes require standards-aware review, not compilation alone;
- changes to DOM/CSS emitted behavior should inspect the actual generated/observable value when feasible;
- promise/callback/event/listener changes require error/lifetime/identity review;
- retained `JSClosure` or similar lifetime changes require explicit ownership/cleanup evidence;
- wasm-only behavior must not be inferred from native-only execution;
- native fallback behavior must not be presented as browser validation;
- manifest/target changes require `Package.swift` graph review and appropriate package validation;
- new/migrated concurrency-sensitive code must be clean under Swift 6.4 strict-concurrency diagnostics and must not add unchecked/unsafe escape hatches without reviewed proof;
- the browser/Wasm production path must remain free of broad `Foundation` imports and `Foundation.*` references under `FOUNDATION-006`; native-only guarded imports must be proven unreachable from `wasm32` and concretely justified;
- one-shot promise/API modernization verifies the async/await surface and does not add redundant completion-handler alternatives without an explicit compatibility reason;
- substantial API, source-topology, dependency, builder, overload, or generic changes capture the compile-time/Wasm evidence required by `PERFORMANCE.md`.

Green tests/builds are evidence, not architecture proof. Independent source/diff/owner review remains mandatory.

## 5. Performance Evidence

For changes routed through `architecture/PERFORMANCE.md`, capture an appropriate before/after subset of:

- clean build time;
- representative incremental build time;
- final Wasm byte size;
- source-file count/topology delta;
- dependency/target graph delta;
- compiler warnings/type-check pain revealed by the experiment.

Performance evidence must come from the canonical Swift 6.4 DevContainer and should change one major variable at a time when practical.

Do not treat tiny timing differences from one noisy run as proof. Preserve raw measurements in `.artifacts/**` and promote only stable conclusions.

## 6. Missing Tool / Runtime Capability

If the coordinator/reviewer cannot directly run a required compiler/test/browser/runtime check, use the focused read-only verification delegation defined by `DEVELOPMENT_ORCHESTRATION.md` and `ARTIFACTS_WORKFLOW.md`.

Do not silently downgrade required evidence because the current tool surface lacks the capability.

## 7. Milestone Gate

For substantial roadmap milestones, strict validation and required browser/runtime acceptance are followed by the independent whole-milestone conformance review defined by `DEVELOPMENT_ORCHESTRATION.md` before stable milestone state is marked complete.

This extra gate does not apply to trivial docs/format-only tasks or isolated low-risk fixes.

## 8. Git Gate

Validation success does not authorize staging, commit, push, or history mutation. Those operations remain governed by `COMMIT_RULES.md` and explicit maintainer instruction.
