# Parallel Development

Focused stable owner for SwifWeb linked-worktree development.

**Lazy-load rule:** do not read this file for ordinary single-checkout work. Load it only when creating, operating, auditing, handing off, or integrating a parallel worktree lane.

Concrete active paths, branches, base SHAs, lane status, launch prompts, and migration state belong in the primary checkout's `.artifacts/parallel/**`, not here.

## Core Model

Exactly one checkout is the **primary canonical development line**.

Primary owns:

- shared architecture and governance;
- package-wide target/dependency decisions;
- canonical public API decisions;
- shared `WebFoundation` bridge policy;
- final cross-lane reconciliation/integration.

A parallel lane is subordinate even when locally complete/audited.

## Lane Bootstrap

Create a lane only when isolated parallel work is materially useful and its scope/integration boundary are clear.

Every lane starts from an explicit committed base:

```text
BASE_COMMIT
BASE_SUBJECT
BASE_RATIONALE
```

Never:

- copy dirty primary files into a lane as ancestry;
- treat uncommitted primary bytes as a committed base;
- delete/recreate an unexplained existing worktree for convenience;
- use detached-first development as the normal lane model.

If a lane needs shared behavior that exists only in newer/uncommitted primary work, report `PRIMARY_SYNC_REQUIRED` and reconcile through primary rather than silently copying it.

## Canonical Artifact Authority

Lane coordination artifacts live only under the **primary checkout**:

```text
<PRIMARY_REPO>/.artifacts/parallel/<lane-slug>/
```

A lane worktree must not establish a competing coordination-artifact authority.

Use the lane worktree for lane source/Git/package operations and the primary checkout for current stable-governance reads plus canonical lane-artifact writes.

## Governance Loading

A lane uses current primary stable governance, not merely the historical docs frozen in its base commit.

Load only the owners required by the lane task under `CONTEXT_LOADING_RULES.md`; source facts tied to the lane revision must still be verified against actual lane source.

## Shared-Contract Gates

If a lane needs a newer shared primary capability not in its base:

`PRIMARY_SYNC_REQUIRED`

If a lane discovers/proposes a change to common API, `WebFoundation` bridge policy, package graph, architecture owner, or another lane's contract:

`CROSS_LANE_INTEGRATION_REQUIRED`

The lane may research/propose or implement an explicitly authorized branch-local candidate, but final shared-contract acceptance belongs to primary.

## Integration Handoff

Before primary integration, a lane reports at minimum:

```text
base commit
exact branch HEAD
checkpoint commit inventory
changed paths vs base
validation/audit/runtime status
stable-doc candidate changes
known primary overlap
PRIMARY_SYNC_REQUIRED state
CROSS_LANE_INTEGRATION_REQUIRED state
recommended reconciliation strategy
```

Primary/maintainer chooses merge/cherry-pick/rebase/reimplementation/reconciliation strategy. A lane never integrates itself merely because its local branch is clean.

## Git Safety

Lane staging/commit/push follows `COMMIT_RULES.md` and explicit authorization.

Checkpoint commits belong only to the lane branch. A subordinate lane must not stage/commit primary source or canonical `.artifacts/**`.

Push/history rewriting remain separate gates.

## Stable vs Transient Boundary

Keep here only reusable worktree invariants. Keep absolute worktree paths, active lane roster, branch names/base SHAs, current blockers, artifact/report hashes, session prompts, and one-time handoff snapshots in `.artifacts/parallel/**`.
