# Tasks Archive

Compact completed-task index for outcomes useful to future agents. Do not load by default; current source, manifest, and owner docs remain authoritative.

## M0 — Swift 6.4 Canonical DevContainer Baseline

Completed 2026-11-23. Established Swift 6.4.3 as the canonical SwifWeb DevContainer baseline with the official `swift-6.4.3-RELEASE_wasm` SDK, clean native package build, WebTests 4/4, representative Web/Worker/SharedWorker Wasm builds, accepted full-DX Wasm-size evidence, corrected Worker/SharedWorker ownership and ARIA compilation blockers, and a CLEAN independent whole-milestone audit after governance correction. Current owners: `ROADMAP.md`, `PROJECT_MEMORY.md`, and the relevant architecture documents.

## M1 Wave 04 — EventTarget / Storage lifetime production

Completed 2026-11-30 as a bounded M1 wave, not as whole-M1 closure. Established stable EventTarget registration identity, persistent/once/capture/abort cleanup, actual receiver preservation, deterministic affected-owner teardown, nested Storage shutdown forwarding, and the reviewed specialized ServiceWorker/XHR/Worker migrations. T05 passed source/native/Wasm acceptance. T06 upgraded the accepted candidate to JavaScriptKit 0.64.0 to restore the Swift/Wasm async executor path, then passed full normal and manual-release browser acceptance and a CLEAN independent final evidence audit. Remaining M1 callback surfaces are owned by `TASKS.md`; do not infer that ForEach, standalone EventListener, every API-specific callback owner, or whole M1 was closed here.

## GOV-001 — Agent governance control plane

Completed. Reworked the repository's agent documentation around explicit authority, PLAN → IMPLEMENT → AUDIT, focused context loading, unique architecture-ID ownership, source/skill routing, portable external evidence, and separated task/decision/debt/history state. Current owners: root `AGENTS.md`, `SYSTEM_RULES.md`, and `ARCH_INDEX.md`.

## Scope Rule

Entries retain only task identity, durable outcome, and current owner/reference. Do not store file inventories, command logs, validation transcripts, staging state, or implementation diaries here.
