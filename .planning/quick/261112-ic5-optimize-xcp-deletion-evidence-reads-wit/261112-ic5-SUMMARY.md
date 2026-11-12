---
phase: quick-261112-ic5
plan: "01"
status: incomplete
verification: awaiting-desktop-authorization
date: 2026-11-12
files_modified:
  - src/actions/xoacongtrinhphu.lsp
commits: []
---

# XCP duplicate evidence-read consolidation — awaiting desktop verification

## Implemented, not yet accepted

Task 1 prepared by the requested Haiku executor from the Sonnet plan. Only the live action source changes: 8 insertions, 14 deletions across `xcp-delete`, `xcp-revalidate-after-delete`, `xcp-station-cleanup` and `h566-op-xoacongtrinhphu`.

- Each erase batch delegates its complete post-batch verification to the existing after-delete validator once, rather than rereading survivors/markers immediately in its caller.
- Marker snapshots must match their immutable complete-witness rows; one fresh complete registration census/DXF/all-application-XDATA/owner check verifies those rows in each observation.
- Both pre-erase validations, the native target authorization/erase loop, fresh hidden-source checks, independent combined pre-close observation, journal comparisons and error/rollback/Undo logic remain.
- No classification, geometry, tolerance, manifest, UI, backup or other production-source change.

Action SHA-256: `822d5cf7dbf4e53d41057e0e473a79f5ad2d72ba3c16cf10891787e95f46bc21`.

## Static evidence

Executor reported:

- S1 passed: exactly one UTF-8 BOM, CRLF and balanced LSP.
- S2 passed: boundary call counts `[1,1,1,0,0,1,0]`.
- S3 passed: unmodified function forms, target erase loop and error handler preserved.
- `git diff --check` passed; orchestrator independently repeated that check and inspected the scoped diff.
- Untouched backup SHA-256 remains `b74f0213bef39ed868b9c50006c00da6a244a7bf8a129625d286cdf483a5ea30`.

Runnable static commands are recorded in `261112-ic5-PLAN.md`, S1/S2/S3. No mock/stub/fake AutoCAD runtime or fixtures were created, run or changed. No legacy aggregate test suite was run by the executor. Planner separately reported pre-existing static-contract failures: `check_aux_cleanup_contracts` — "R-02 slope roles must be an explicit classifier input"; `check_header_cleanup_contracts` — "nonempty geometry must retain the original R-02 classifier". These were not fixed or rerun by the executor and are not an overall PASS.

## Graph limitation

Upstream impact was attempted for all four edited functions. GitNexus returned target not found / risk UNKNOWN, not LOW. The refreshed graph still does not resolve this live AutoLISP flow. Text-confirmed callers: `gui-op -> h566-op-xoacongtrinhphu -> xcp-delete / xcp-station-cleanup`; station cleanup also invokes `xcp-delete`. The independent combined after-delete check remains. Backup definitions are outside the runtime manifest.

## Blocking desktop checkpoint

**Chưa xác minh trực tiếp trên AutoCAD.** Tasks 2 and 3 are pending direct-user authorization and exact drawing/window scope, or the user's own controlled H566 run and native readback.

An initial read-only COM query found AutoCAD 25.0 idle on `D:/projects/kcs-tool/workspaces/4. tra_linh/TNTK-DDTL/08_DTL_VNR_B=22m_Km121+000-Km123+861_V4(Chinh DD CT).dwg`, CLAYER=0, UNDOCTL=53, CMDACTIVE=0, CMDNAMES empty. This historical observation is neither current-state assurance nor permission to delete/Undo. Civil3D MCP was unavailable; the AutoCAD natural-language status call returned no usable result.

No source reload, H566/DCL test, selection, erasure, repeat or Undo was performed in this task. No DWG was saved. The source is unstaged/uncommitted. Do not mark this quick task complete or claim a speedup against the supplied 10.516-second baseline.

Required next evidence: same authorized real DWG and fresh precise window; actual H566 > Vẽ hình > Xóa công trình phụ; exact target/survivor comparisons, registered-source preservation, layer/state restoration, fresh repeat and separately verified one-operation Undo; comparable nonempty-run timings/read counts. Nested timers in the supplied log overlap and must not be summed. If the original input cannot be restored/reproduced exactly, disclose the uncontrolled comparison rather than infer a speedup.
