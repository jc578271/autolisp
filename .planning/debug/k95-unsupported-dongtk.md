---
status: resolved
trigger: "Bo K95 initially rejects A7CB81; after LINE reader correction it creates only the left side. User requires the right side too."
created: 2026-11-11
updated: 2026-11-11
---

## Current Focus

hypothesis: Confirmed on the 77-atom native source graph: Taluy Trai produces only the 35.7982359487 m2 left ring; H566_dongtk, Le KGC Phai and Taluy Phai independently produce the source-closed 55.9161613311 m2 right ring. First-layer-only job enumeration silently omits that valid ring.
test: Keep first-layer priority, then try remaining configured source-layer components with the existing greedy picker. Supplemental rings must be source-closed; retain canonical duplicate suppression and all existing validators. Reload and test through actual H566 DCL; preserve existing A7CB83.
expecting: Exactly two native K95 rings, total 91.7143972798 m2 (91.71 at design-table precision), no generated closure, no duplicates on repeat and no original/pre-existing entity changes.
next_action: none for the reported station; both-side H566 DCL run, rerun suppression, native geometry/source-edge proof and drawing safety readbacks verified

## Symptoms

expected: Bo K95 outlines both intended sides at the reported cross-section.
initial_actual: H566 rejected the station with nguon-khong-ho-tro A7CB81 [H566_dongtk].
current_actual: LINE rejection is corrected; actual H566 run produces one left-side outline, area 35.7982 m2. User confirms only the left side is outlined.
reproduction: H566 > Vẽ hình > bo k95, corners (423440,2526088) and (423515,2526120), CT9 cọc 1 KM121+015.51.
timeline: Unknown; inspect current source and real drawing.

## Constraints

- Existing checkout only; workflow.use_worktrees=false; repo writers sequential.
- No commit/push/staging. Preserve screenshots/17.png and unrelated files.
- Graph-first queries/context and upstream impact before each symbol edit. UNKNOWN is unresolved; confirm all callers in source and warn before HIGH/CRITICAL.
- Minimal root-cause fix, no new public command. Preserve UTF-8 exactly one BOM and CRLF for LSP/DCL.
- No mock/stub/fake runtime or synthetic AutoCAD fixtures. Static checks and actual AutoCAD desktop only; use the H566 DCL flow.
- User authorized reload and test this exact section on the currently open DWG, without source/pre-existing-output modifications and without saving DWG.
- Confirm correct drawing, scope, idle and Undo state before each mutation; close only owned dialogs/groups.
- Desktop became unavailable during repeat test; user interrupted the unlock question and now reports only left side. The repeat command returned, and current COM state is idle. Do not assume duplicate check succeeded.
- Keep result A7CB83 and any other user/pre-existing outputs untouched in further tests; re-snapshot before further mutation.

## Evidence

- AutoCAD 2025 desktop connected by COM; Civil3D MCP localhost:8080 unavailable.
- Actual DWG: D:/projects/kcs-tool/workspaces/4. tra_linh/TNTK-DDTL/08_DTL_VNR_B=22m_Km121+000-Km123+861_V4(Chinh DD CT).dwg.
- A7CB81: AcDbLine on H566_dongtk, ACI 2, H566REG V2 GUIDE, start (423476.64341984328,2526105.2632604335,0), end (423476.64341984328,2526090.6298338743,0), normal (0,0,1).
- Live Bo K95 layer order: Taluy Trai,Le KGC Trai,K98,H566_dongtk,H566_duonghientrang,Le KGC Phai,Taluy Phai. CPDG-RAD=70.
- Original failure reproduced through actual H566 DCL for the exact region and one station from 887 markers.
- Native LINE parameters: 0.0 to 14.6334265592; old cp-dap-audit-points integer-parameter guard returned nil before Z validation. h566-read '(0 8 10 11) read correct endpoints.
- Shared cp-dap-audit-points corrected in src/functions/dap-jobs.lsp: LINE reads exactly its native WCS DXF10/11 endpoints with XY/Z validation; polyline integer sampling unchanged. No guide-layer denylist added.
- Upstream impact for cp-dap-audit-points and dap-jobs.lsp returned UNKNOWN; index lacks AutoLISP symbol edges. CLI index refreshed at b1749b1. Source callers: cp-dap-trace-z, cp-dap-trace-path-edges, cp-dap-path, and XCP sites at src/actions/xoacongtrinhphu.lsp:277,597,1696. Preserve all callers' fail-closed checks.
- Static checks passed for modified dap-jobs.lsp: balanced parentheses/strings, UTF-8 single BOM, CRLF, no trailing whitespace; git diff --check passed.
- Entry reloaded all 47 modules successfully on AutoCAD desktop; actual A7CB81 now yields two audited endpoints and two path endpoints.
- Actual H566 DCL post-fix run created A7CB83: closed LWPOLYLINE, 22 vertices, layer 566_LOPDAP, ACI 3, native Area 35.7982 m2 (left side). No generated-closing diagnostic printed.
- Before first mutation: 4,909 actual source/output entity snapshots; last handle A7CB81; no existing 566_LOPDAP output/layer. After run, all 4,909 original entget/XDATA snapshots unchanged. CLAYER=0 and UNDOCTL=53 before/after, owned Undo bit8 cleared. No DWG save command issued.
- User's subsequent report: “đã bo được, nhưng chỉ bo được bên trái”. Do not treat left-only result as full success.
- Current actual COM state after report: same DWG, idle=true, CMDACTIVE=0, CMDNAMES empty, UNDOCTL=53, CLAYER=0, DBMOD=53.

## Eliminated

- LINE unsupported by type or Z mismatch: native endpoints are valid and planar; actual failure was integer curve-parameter assumption.
- Excluding H566_dongtk alone as original fix: this would mask the shared LINE reader defect and silently change the configured source set.
- Replacing K95 selection with CPDG largest-face enumeration without checking semantics: README K95 contract explicitly uses greedy first-layer anchors, no union/divider removal or area-based selection.

## Follow-up fix and native evidence

- Upstream impact before cp-dap-trace-bucket-job edit returned UNKNOWN / target not found. Exact source search resolves its sole direct caller cp-dap-trace-jobs, used by cp-bo-run DAP and kb-k95-rings. The latter recognizes the same K95 fill during K98 extension; no edit was made to K98 orchestration.
- cp-dap-trace-bucket-job now preserves the first layer's existing selection, then tries remaining configured layer components with the same picker. Later-layer candidates are accepted only with nil generated-closure metadata. Existing canonical same-ring suppression eliminates repeated left/right discoveries.
- README's K95 contract documents the supplemental source-closed anchors; no union, face enumeration, source deletion, divider removal, tolerance increase, or extra closing segment was introduced.
- Both edited LSP files passed lexical/static checks: balanced parentheses/strings, UTF-8 single BOM, CRLF and clean whitespace. git diff --check passed.
- Re-snapshot before the follow-up H566 run: 4,910 real source/pre-existing-output entities, last handle A7CB84 (the currently existing left outline). Loader reloaded all 47 modules and returned two real source-closed jobs: left 35.7982359487 and right 55.9161613311 m2, generated-closure metadata nil for both.
- Actual H566 DCL run on the same cọc1/section added only right outline A7CB85; existing left A7CB84 was retained. Native readback found exactly two closed LWPOLYLINEs on 566_LOPDAP, ACI3: left22 vertices / 35.7982359487 m2 and right17 vertices / 55.9161613311 m2. Native area total91.7143972798 m2, matching the design table91.71 at 2 decimals.
- Source-edge proof against the actual 77-atom graph returned T for every edge of both actual result rings. No synthetic fixture or geometry reimplementation was used.
- Ran H566 > bo k95 again using identical corners. Final full native readback retained exactly the same two handles A7CB84/A7CB85 and areas, with zero new entities after the first corrected run. All 4,910 source/pre-existing-output snapshots and both prior result snapshots remained identical. Both rings' every edge is proven against the real source graph. CLAYER=0, UNDOCTL=53 (owned group bit8 cleared), DBMOD=53. Final COM state confirmed idle=true, CMDACTIVE=0 and CMDNAMES empty on the expected DWG. No DWG save or Undo command was sent by verification.
- GitNexus detect-changes reported four changed files/two Markdown section symbols and low risk, but it did not resolve the modified AutoLISP functions. That result is NOT an all-clear for runtime blast radius; the pre-edit UNKNOWN and source-resolved callers still govern. No commit was made.
- .planning/STATE.md was updated by the context hook (timestamps/state_head/exhaustion note), not by the fix; it is left intact.

## Native artifacts

All are actual desktop controls/readbacks in C:/Users/ngleh/AppData/Local/Temp/:
- h566-k95-desktop-control-20261111.ps1 (COM/UIAutomation driver, no simulated runtime)
- h566-k95-guide-params-20261111.txt
- h566-k95-native-before-20261111.txt
- h566-k95-reload-20261111.txt
- h566-k95-run1-readback-20261111.txt
- h566-k95-baseline-dialog-20261111.png
- h566-k95-result-unobscured-20261111.png

Read-only native regression on this exact drawing after load:
```lisp
((lambda (en)
   (equal (cp-dap-audit-points en)
          (list (vlax-curve-getStartPoint en) (vlax-curve-getEndPoint en))))
 (handent "A7CB81"))
```
This probe is supplemental, not a replacement for H566 DCL verification.

## Resolution

root_cause: Two causes: shared LINE reader assumed integer vertex parameters; then first-layer-only anchor enumeration omitted a valid source-closed right-side ring owned by later configured layers.
fix: src/functions/dap-jobs.lsp LINE-specific WCS endpoint branch; src/functions/dap-trace.lsp first-layer-priority plus deduplicated source-closed supplemental layer anchors; README behavior note.
verification: Actual AutoCAD 2025 desktop / H566 DCL / CT9 cọc1 KM121+015.51: left35.7982359487 m2 and right55.9161613311 m2, total91.7143972798 m2; closed ACI3 polylines on566_LOPDAP. Every output edge proven by native source atoms. Rerun produces zero duplicates and retains both exact output snapshots. All4910 original/source/pre-existing-output snapshots unchanged, CLAYER restored, owned Undo group closed, no save. Static format/diff checks passed. Other stations, K98-extension UI and XCP destructive operations were not exercised; do not claim broad regression acceptance.
files_changed: [src/functions/dap-jobs.lsp, src/functions/dap-trace.lsp, README.md]
