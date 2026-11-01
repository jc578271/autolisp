---
phase: quick-261101-ncc
plan: "01"
status: complete
subsystem: dap-trace
tags: [bo-k95, anchor-selection, native-regression]
requires: [quick-261101-lf2]
provides:
  - "Retry real first-layer anchors when the canonical anchor cannot produce a clockwise ring"
  - "Fallback requires source closure; existing canonical endpoint behavior is unchanged"
  - "Native AutoLISP RED/GREEN and read-only H5 source computation"
affects: [src/functions/dap-trace.lsp]
tech-stack:
  added: []
  patterns: [AutoLISP, PowerShell GetActiveObject]
key-files:
  created: [scripts/check_k95_anchor.ps1]
  modified: [src/functions/dap-trace.lsp, scripts/check_drawing_inputs.py, README.md, docs/autolisp.md]
key-decisions:
  - "Preserve successful canonical results and one accepted ring per first-layer component"
  - "A retried anchor may not manufacture an endpoint chord through a tail"
  - "Actual H5 selector computation is not GUI/output/Undo acceptance"
completed: 2026-11-01
---

# Quick 261101-ncc: Restore the omitted left Bo K95 ring

**Implementation complete; native computation passes. Public H566 drawing creation, rerun and one-U acceptance remain pending.**

## Root cause and fix

The original bucket tried only the lexicographically smallest first-layer atom in each component, in its two directions. Failure discarded that component even when another real atom bordered a valid ring. The right component could succeed, hiding the omission.

`src/functions/dap-trace.lsp:121` now selects an anchor through `cp-dap-trace-pick`. It tries real atoms in canonical order, each in the original two directions, with the unchanged FULL traversal graph and unchanged greedy walker. It stops at the first acceptable ring and returns that anchor's actual source record. The bucket retains the seven-field job layout and ring deduplication.

Successful initial anchors are unchanged, including the established endpoint-closure exception. **After an initial failure, fallback must source-close:** no new chord is allowed to turn a tail into an artificial triangle. No source vertex, tolerance, topology, branch policy, ownership, output lifecycle or public command changed.

## Actual H5 evidence: computation only

The resumed native probe read the current in-memory ordered Bo K95 inputs and the 18 source entities previously inspected near H5, Km35+500, in `TN_KM35-KM40_  TKKTPD.dwg`. The real collector produced 118 atoms with no collect error. All fixture/diagnostic variables were dynamically localized.

| Component | Original canonical directions | Corrected selection |
|---|---|---|
| Left source `22A5294` | `duong-bao-tu-cat`; then counterclockwise endpoint closure, signed area about +47.4435, so neither accepted | Real source-closed ring, 9 vertices, signed area about -0.392102, no generated closure |
| Right source `22A5295` | Source-closed clockwise ring; other direction self-intersects | Same source-closed ring, 39 vertices, signed area about -17.4522; normalized ring matches existing output `296C67B` |

A first implementation that accepted any clockwise fallback exposed a further trap on the actual left sources: an earlier fallback generated a small triangular chord (area about -0.125220) before reaching the true ring. The final source-closure guard rejects that shortcut. This is why simply retrying all clockwise walks is insufficient.

The diagnostic used known source handles, not the original transient GUI crossing set or a fresh nearest-station ownership reconstruction. It proves the actual source collector/selector computation, not the complete public H566 action.

Native before/after guards passed for document identity, ModelSpace count, Saved, CLAYER, OSMODE, CMDECHO, UNDOCTL and view. No drawing entity was created, modified or deleted; no DWG was saved. The source modules were loaded into the existing AutoCAD session for native computation.

Read-only H5 evidence: `%TEMP%/h566-h5-probe-357f74deb9a74859979eb5249813f2d8.txt` (temporary, not committed).

## Runnable verification and actual results

```powershell
powershell.exe -NoProfile -NonInteractive -File scripts/check_k95_anchor.ps1
```

This dependency-free runner attaches only to an existing idle AutoCAD, loads five checkout-relative modules, executes actual production AutoLISP, times out on missing output and compares drawing/session state. It creates no drawing fixtures and invokes no drawing action or system-variable write.

| Check | Actual result |
|---|---|
| Canonical-only extraction, original tail fixture, expected `FAIL:left-ring-missing` | Intended native RED; right/canonical/endpoint controls passed; CAD state unchanged |
| Unrestricted fallback, bent real-valued tail, expected `FAIL:left-generated` | Intended native RED for the artificial closure trap; CAD state unchanged |
| Final selector, bent tail and reversed source order AND endpoints | Native PASS; source-closed left ring and unchanged right, canonical and endpoint controls; flat open chain rejected; used atoms real only |
| `python -I -X utf8 scripts/check_drawing_inputs.py` | PASS: all 9 OFFLINE source-contract checks; not native acceptance |
| LSP byte check | 266 lines, exactly one UTF-8 BOM, 266 CRLF and 266 LF |
| `git diff --check da8b9ed620ee6ac1da2703d2bb2f8749953a0e66` | PASS |
| Diff of loader, manifest, GUI, inputs, utilities, topology, low-line, trim-repair and boundary lifecycle against baseline | Unchanged |

Final native regression evidence: `%TEMP%/h566-k95-anchor-8be4110da3d24fdbb701cdc438c53e99/result.txt`: `NATIVE-K95-ANCHOR=PASS; CAD-STATE=UNCHANGED`.

Earlier host-busy/RPC failures were not counted as RED or PASS. On resume the original open-endpoint control initially had the wrong orientation, and the bent fixture initially used integer arithmetic unlike native curve reads; those fixture errors were corrected before counting intended RED/GREEN. Transient null ActiveDocument failures were also reported as incomplete, not silently accepted; the final successful runs passed the unchanged-state guards.

## Files and commit

- `src/functions/dap-trace.lsp`: one small selection helper and bucket wiring, BOM/CRLF preserved.
- `scripts/check_k95_anchor.ps1`: one native behavioral regression runner, including generated-fallback rejection.
- `scripts/check_drawing_inputs.py`: existing safety assertions follow the extracted selector; no unrelated check removed.
- `README.md`, `docs/autolisp.md`: narrow anchor contract, module count and native-check instructions.

Implementation commit: `8626d91` — `fix(261101-ncc): retry real K95 anchors after failed tail`.

## Graph coverage

Upstream impact for the edited AutoLISP symbols returned UNKNOWN/not found. Exact text callers were checked: `cp-dap-trace-pick` is called only by `cp-dap-trace-bucket-job`, which is called only by `cp-dap-trace-jobs`; the production route is `cp-bo-run("DAP")`. The graph has no resolved AutoLISP call/process coverage and is stale at `3330cdf`; UNKNOWN was not treated as LOW.

`detect_changes(scope="all")` was run before the implementation commit after staging the new runner. It was not partial/truncated, but only resolved documentation symbols, so its zero affected-process count is not an application safety verdict. The scoped source diff, text callers and native checks provide the additional evidence. No reindex, Git/GSD configuration change, dependency installation or push was performed.

## Pending human acceptance

On a user-opened disposable copy, APPLOAD `src/hoang_566.lsp`, use H566 -> Vẽ hình -> Bo K95 with the confirmed inputs and H5 selection. Confirm the left outline appears on `566_LOPDAP`, ACI 3, and existing right `296C67B` is retained. Check one-U removes only newly created output; recreate and rerun without duplicates. These drawing mutations were NOT run automatically on the unsaved original. No full GUI/Undo acceptance is claimed.

The user's `screenshots/2.png` remains untouched and outside the commits. ROADMAP and milestone completion are unchanged.
