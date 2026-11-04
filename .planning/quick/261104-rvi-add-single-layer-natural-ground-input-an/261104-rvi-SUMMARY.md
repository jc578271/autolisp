---
phase: quick-261104-rvi
plan: "01"
status: complete
subsystem: k98-ground-admission
tags: [autolisp, dcl, k98, natural-ground, fail-closed]
requires:
  - Existing common natural-ground key, replacing picker, GUI snapshot and K98 side classification
provides:
  - Visible single-layer natural-ground pick/display/clear
  - Independent strictly-below admission of original K98 upper side endpoints
  - Explicit native kb-ground-demo and offline wiring/format regression
affects: [k98-sides, drawing-inputs, gui-snapshot]
tech-stack:
  added: []
  patterns: [existing GUI request dispatch, finite same-X interpolation, isolated Core Console]
key-files:
  created: [scripts/check_k98_ground.py]
  modified: [src/hoang_566.dcl, src/screens/pld.lsp, src/screens/main.lsp, src/inputs/layers.lsp, src/screens/snapshot.lsp, src/functions/k98-side.lsp, src/actions/bienk98.lsp]
key-decisions:
  - Reuse the exact existing natural-ground common key, replacing picker and snapshot store; no key/schema/loader changes.
  - Ground authorizes a side only; preserve the existing native EXTEND target, copies, readback and Undo lifecycle.
  - Gather the explicit ground layer once; unresolved local geometry/ownership never licenses an extension.
  - Use one explicit demo and concise source checker rather than the oversized fixture tracer, as authorized.
completed: 2026-11-04
duration: 26min
commits: 0
plan_head_before: f12c86b8dc69a68f6e2e70574c1a74b92ad3b1bf
plan_head_after: f12c86b8dc69a68f6e2e70574c1a74b92ad3b1bf
actuals:
  tokens: 7373
  tasks: 3
  commits: 0
---

# Quick 261104-rvi Plan 01: Natural-ground input and K98 side admission

H566 now displays one replaceable Đường tự nhiên layer and admits each original outward K98 upper endpoint only when strictly below unique finite ground at the same X.

**Completion scope:** all three runtime tasks and the authorized minimum checks delivered. Desktop acceptance remains pending. **No staging or commits; all implementation changes remain pending.** STATE.md, ROADMAP.md, configuration, instructions, branch and worktree layout were not changed.

## Tasks delivered

| Task | Result | Commit |
|---|---|---|
| 1 | DCL display/pick, exact existing-key wiring, strict collector/reader, per-side gate before copying | None — not authorized |
| 2 | Independent clear through existing dispatcher, sample removal and existing persistence rollback; calibration clauses unchanged | None — not authorized |
| 3 | Single-layer save/load validation, explicit kb-ground-demo and concise checker | None — not authorized |

## Runtime details

- The GUI keeps natural ground in its existing common-key branch, not the multilayer or station/text classifiers. Picker replacement/cancel and snapshot persistence are reused; clear removes its own sample and retains the existing rollback.
- Invalid/missing/hidden configured ground layer stops sides mode before output. A visible locked ground layer remains readable. Bottom mode does not require, collect or compare ground.
- Ground is gathered once from the exact selected layer and authoritative GUI selection, without a geometry type filter that could hide unsupported competitors. Unlocalizable metadata/visibility/box failures refuse the sides run.
- Supported ground is open, straight LINE/LW/heavy 2D polyline with proven positive XY plane and numeric coordinates. Fitted/closed/bulged/3D/nonplanar or unreadable geometry fails closed. Polyline points are normalized to their proven elevation; drawing Y remains the comparison height.
- Actual finite same-X intersections are filtered by the station circle/window. No extrapolation or X-gap tolerance; shared vertices coalesce, vertical/degenerate intervals and multiple heights refuse. Distinct ground entities remain distinct even when coincident.
- Ground checks reuse station bucketing and drawing-space readers. Proven other spaces/planes/stations are excluded; unresolved relevant ownership refuses only the affected side. The shared K98 diagnostic is dynamically localized. Above/equal creates no copy and does not erase an eligible opposite side.
- Existing source classification, bottom specification/publication, native side copy/EXTEND/readback and error/Undo cleanup were preserved. Success wording no longer claims two sides.

## Verification evidence

| Command/check | Actual outcome |
|---|---|
| Contract unittest wrapper before implementation | Exit 1, one target assertion failed: missing kb-ground-records; not a parser/import/loader failure |
| GSD tdd-red-evidence against red-evidence.json | RED_EVIDENCE_OK; semantic assessment recorded as source-contract RED only |
| Same contract unittest wrapper after implementation | Exit 0, 1 test OK |
| python -I -X utf8 scripts/check_k98_ground.py | Exit 0, wiring/format/public-command contracts PASS |
| python -I -X utf8 scripts/check_k98_ground.py --native | Exit 0, actual production AutoLISP kb-ground-demo PASS, plus offline contracts PASS |
| python -I -X utf8 scripts/check_drawing_inputs.py | Exit 0, all 9 offline checks PASS |
| python -I -X utf8 scripts/check_legacy_source.py | Exit 0, portable source literals PASS |
| python -X utf8 scripts/check_finish_line.py | Exit 0, offline contracts PASS; its desktop acceptance remains PENDING |
| Read-only comparison against current HEAD | All 23 pre-existing k98-side definitions unchanged; complete enclosing bottom-specs, bottom-publication and side-native-writer forms unchanged; error/Undo handler unchanged |
| git diff --check HEAD -- | Exit 0 |
| Source format and stub scan | Edited LSP/DCL retain exactly one UTF-8 BOM and CRLF-only newlines; no added stubs/TODOs/skipped tests found |

The native demo exercises below/above/equal, a tiny positive below difference, slope, reversed endpoints, shared vertex, positive X gap, no extrapolation, vertical/degenerate cases, ambiguous heights, circle/window filtering and both independent left/right numeric decisions. It has **no load-time invocation**. Final native evidence is retained at `C:/Users/ngleh/AppData/Local/Temp/h566-ground-check-4xd3ope3/` (result.txt, console.log, runner inputs). The child used a separate isolated profile, no input DWG and a 60-second timeout; no live desktop attachment, saves or trust changes occurred.

The parent independently reran the native demo and all listed offline regressions successfully. A separate disposable native-entity probe could create LINE entities, but real entity integration was **PENDING**, not PASS: `vlax-ename->vla-object` returned a catch-all error and the fixture stopped with `bad argument type: VLA-OBJECT nil` before assertions. A second isolated capability probe confirmed the COM limitation; no production code or trust settings were changed to work around it. Evidence: `C:/Users/ngleh/AppData/Local/Temp/h566-ground-integration-6x7ayry7/` and `C:/Users/ngleh/AppData/Local/Temp/h566-ground-entity-probe-m_74rnw9/`.

These checks do **not** constitute callback/persistence/action fixture integration or desktop operation acceptance. The full tracer/per-function fixture suite and old native PowerShell runners were not run. In particular, the two desktop-attaching K95 scripts were never executed.

## Graph impact and limitations

Before editing, upstream impact was run for gui-actions, gui-fill, c:H566, gui-clear-field, gui-snap-ok, gui-snap-save and kb-extend-run in repository autolisp. Every result was target-not-found / **risk UNKNOWN**, with no graph-resolved callers; none was a LOW-risk clearance and no HIGH/CRITICAL verdict was returned. The K98 concept query returned no processes/definitions. No re-index was performed.

Targeted source confirmation after those empty results established:

- gui-show calls gui-fill/gui-actions; c:H566 dispatches pick/clear/operations.
- gui-clear-field is used by c:H566 and gui-lay-loop; snapshot save is shared with the main GUI, layers dialog, clear-all, KL calibration and trace action.
- gui-snap-load invokes gui-snap-ok through vl-catch-all-apply.
- kb-extend-run is shared by h566-op-morongbienk98 (sides) and h566-op-bienk98 (bottom).

Final `detect-changes --scope all --repo autolisp` reported: **7 changed tracked files, no indexed symbols overlapping their hunks — not a clean tree.** The new untracked checker is additionally covered by its execution, not by that graph mapping. AutoLISP runtime callers/processes remain unresolved by the index; the source confirmations and checks above are the available evidence.

## Deviations and remaining acceptance

- Ponytail scope adjustment was recorded briefly in PLAN.md: one explicit demo/checker replaces the elaborate callback-to-action tracer, per-function fixture suite and fixed-baseline tests. This was an implementation default, not a separate user approval. No framework or dependency was added.
- Commit/state-update defaults were intentionally not followed: implementation authority did not include commit authority; the parent owns quick-state recording.
- Actuals tokens are chars/4 of the realized source diff plus the new checker, not harness usage. Commit count is measured as zero across the unchanged HEAD range.
- **Desktop UAT PENDING:** DCL pick/replace/cancel/clear/reopen, persisted state/failed-write rollback, below/above/equal and mixed-side operation, missing/ambiguous/unsupported ground, actual EXTEND target/readback, source/current-layer preservation, one-U Undo, and the unchanged bottom button. Perform only after explicit authorization on a disposable drawing. No drawing-level PASS is claimed here.

## Self-Check: PASSED

All 11 delivery/evidence files exist; HEAD remains f12c86b8dc69a68f6e2e70574c1a74b92ad3b1bf; index is empty. STATE/ROADMAP/configuration/instructions have no diff. Final whitespace check passed. No commit was created.
