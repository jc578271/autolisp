---
phase: quick-261112-jh3
plan: "01"
subsystem: geometry-cleanup
tags: [autolisp, autocad, H566, TK, XCP]
requires: []
provides:
  - "Static implementation of TK-only cleanup through the existing H566 operation; native acceptance remains pending."
affects: [H566, XCP-TK-ONLY]
actuals:
  tokens: 13645 # chars/4 over the source diff against the preserved preparation baseline
  tasks: 1
  commits: 0
plan_head_before: 15b88d20fd9eead5835af1b54ae4dd9ea60c57c1
plan_head_after: 15b88d20fd9eead5835af1b54ae4dd9ea60c57c1
tech-stack:
  added: []
  patterns:
    - "Native TK upper-endpoint census with configured-layer seals, including a valid empty local census."
    - "One owned deletion batch with fresh source, layer, TK, ditch, context, journal, and rollback checks."
key-files:
  created: []
  modified:
    - src/actions/xoacongtrinhphu.lsp
key-decisions:
  - "Keep the public H566/DCL route and use actual native TK upper endpoints as the only connection authority."
  - "Remove station/header authority and global registration decoding from the active cleanup path; retain per-source XDATA and native ownership guards."
  - "Do not reload or operate AutoCAD until the user supplies the drawing/scope and explicitly authorizes deletion, repetition, and owned Undo."
patterns-established: []
requirements-completed: []
coverage:
  - id: D1
    description: "TK-only cleanup implementation through H566; static checks pass, but real AutoCAD behavior is not verified."
    requirement: XCP-TK-ONLY
    verification:
      - kind: other
        ref: "PLAN.md lexical gate: UTF-8 BOM, CRLF, balanced forms, obsolete active paths, and scoped git diff checks"
        status: pass
      - kind: manual_procedural
        ref: "Authorized AutoCAD desktop run: H566 > Vẽ hình > Xóa công trình phụ on the approved DWG/window"
        status: unknown
    human_judgment: true
    rationale: "Deletion behavior, drawing preservation, rollback, repeat behavior, and results require a real approved AutoCAD desktop drawing."
duration: unknown
checkpoint_date: 2026-11-12
status: incomplete
---

# Phase quick-261112-jh3 Plan 01: TK-only XCP cleanup Summary

**The source now implements one H566 cleanup batch gated by sealed native TK upper-endpoint evidence; only static checks have passed.**

## Performance

- No AutoCAD timing was collected and no speedup is claimed.
- The existing performance instrumentation remains, including timing for TK evidence collection.
- The one-second target remains an aspiration, not a guarantee.

## Accomplishments

- Replaced active station-ray/header deletion authority with actual native TK upper-endpoint connectivity; headers remain outside the target set.
- TK evidence is keyed by native guide handles, seals all configured guide-layer states, and accepts an empty local census when the configured layers are valid and observable.
- Kept one owned deletion batch with fresh pre-batch and in-batch checks, per-target native authorization, exact journaling, post-batch verification, and verified owned-Undo rollback checks.
- Static lexical, encoding, reachability, and scoped diff checks pass. The active H566 operation no longer reaches station, header, or global registration evidence paths.

## Task Commits

None. The plan explicitly forbids staging and commits; the source change remains uncommitted at the native checkpoint.

## Files Created/Modified

- `src/actions/xoacongtrinhphu.lsp` — active cleanup changed to use the native TK-only evidence path.
- `.planning/quick/261112-jh3-simplify-xcp-to-actual-tk-connectivity-o/261112-jh3-SUMMARY.md` — this incomplete checkpoint summary.

## Decisions Made

- Preserve the existing public H566 command and DCL route.
- Treat the actual upper endpoint of an admitted native TK LINE as the only connection authority; station text, headers, registration records, and registered baselines do not grant protection.
- Keep valid zero-guide local evidence distinct from invalid, hidden, clipped, or unreadable guide evidence.
- Do not run or claim the destructive desktop test without explicit user-provided scope and permission.

## Deviations from Plan

### Auto-fixed Issues

**1. [Rule 1 - Bug] Corrected AutoLISP form balance found by the prescribed lexical gate.**
- **Found during:** Task 1 (static verification)
- **Issue:** Initial static checking detected an extra closing parenthesis and missing closes in edited helper forms.
- **Fix:** Corrected the form endings, then reran the full lexical gate.
- **Files modified:** `src/actions/xoacongtrinhphu.lsp`
- **Verification:** UTF-8 BOM, CRLF, balanced forms, active-path reachability, and both staged/unstaged `git diff --check` passed.
- **Commit:** None; commits are prohibited by this plan.

**2. Orchestrator static verification found malformed control forms despite global balance.**
- The executor's initial lexical gate missed excess IF arguments, a missing NOT close, census/result forms incorrectly nested inside loops, and owner-result placement.
- Corrected these scopes in `xcp-tk-evidence`, `xcp-body-owners`, `xcp-components` and the main action; the native guide anchor is now captured with its already-read record rather than a second handle pass. Reused immutable ditch-component topology within the same classification observation, avoiding repeated identical graph walks. No drawing was loaded or mutated.
- Added `check_source.py`: purely lexical source verification, not an AutoCAD/AutoLISP emulator. It checks BOM/CRLF, balance, IF/NOT/SETQ shape, loop/return placement, local pipeline arities and obsolete-path reachability.
- Executed: `python -I -X utf8 .planning/quick/261112-jh3-simplify-xcp-to-actual-tk-connectivity-o/check_source.py`; result: STATIC ONLY checks passed. `git diff --check` and `git diff --cached --check` also passed.
- Final action SHA-256: `99fb0285bedb6578b25d93ddbd8594bbe31eb2e42f980741279b81e6ae82fb70`. Against the preserved staged preparation source: 287 insertions / 603 deletions, one production file. Staged source was not replaced.

These are source-only checks and corrections. Native acceptance and timing remain pending; no completion claim is made.

## Issues Encountered

- GitNexus impact queries for affected symbols returned `NOT FOUND / risk UNKNOWN`; literal source callers were checked as directed, but graph coverage remains unresolved. The graph was not refreshed.
- No AutoCAD command, source reload, drawing connection, or drawing edit was attempted. The native acceptance gate remains blocked; no native PASS or performance claim is made.

## Known Stubs

None introduced by this task. No mock, stub, fake-runtime, or AutoCAD simulation was created or run.

## Native Checkpoint

**Chưa xác minh trực tiếp trên AutoCAD.** Before a real run, the user must provide the DWG and exact fresh window/handles, confirm AutoCAD is idle, and explicitly authorize deletion, repetition, and restoration through this operation's owned Undo group. The user may run H566 themselves. Do not save the DWG or disturb unrelated Undo operations. Record native readback and any untested cases; static PASS does not satisfy this checkpoint.

## Next Phase Readiness

Task 1's source and static gates are complete. Task 2 remains blocked pending explicit native test scope/permission and real desktop evidence. Do not mark the requirement complete until native verification is recorded.

## Self-Check: PASSED

- The required summary file was created at the planned path.
- The final source passed the prescribed encoding, lexical-balance, active-reachability, and scoped diff checks.
- No task commit is expected at this checkpoint because the user plan explicitly prohibits commits; the current branch HEAD remains `15b88d20fd9eead5835af1b54ae4dd9ea60c57c1`.
