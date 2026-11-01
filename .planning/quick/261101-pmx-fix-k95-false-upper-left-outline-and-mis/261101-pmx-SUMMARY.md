---
phase: quick-261101-pmx
plan: "01"
status: complete
subsystem: dap-trace
tags: [dap, bo-k95, selector, regression]
dependency_graph:
  requires: [cp-dap-trace-walk, cp-dap-trace-anchor-components, cp-dap-trace-area]
  provides: [cp-dap-trace-pick source-closed precedence]
  affects: [cp-dap-trace-bucket-job, cp-dap-trace-jobs, cp-bo-run]
tech_stack:
  added: []
  patterns: [generated-endpoint-last-resort]
key_files:
  created: []
  modified:
    - src/functions/dap-trace.lsp
    - scripts/check_k95_anchor.ps1
decisions:
  - Source-closed clockwise ring found at any real first-layer anchor wins before the saved canonical generated endpoint candidate.
metrics:
  duration: ~20m
  completed: 2026-11-01
actuals:
  tokens: 0
  tasks: 2
  commits: 1
---

# Quick 261101-pmx: K95 false upper-left outline summary

Selector precedence fix only: the canonical generated endpoint closure is now a
last-resort candidate, and a later source-closed clockwise ring in the same
first-layer component is returned first with its own anchor provenance.

## Evidence

- RED before fix (unchanged production + new U/V fixture):
  `NATIVE-K95-ANCHOR=FAIL:left-generated; CAD-STATE=UNCHANGED`
  All earlier controls (right, canonical, endpoint-only) passed inside the
  `cond` chain before reaching the intended left failure.
- GREEN after fix (default expectation):
  `NATIVE-K95-ANCHOR=PASS; CAD-STATE=UNCHANGED`
- Offline inputs contract: `python -I -X utf8 scripts/check_drawing_inputs.py`
  → `PASS: 9 offline checks, no AutoCAD/DWG execution`.
- Commit `748ecea` (source + runner only). README contract text and README
  `dap-trace.lsp` line count remain uncommitted for the parent docs commit.

## Changes

- `cp-dap-trace-pick` keeps the first valid canonical clockwise generated
  endpoint walk aside, continues real first-layer anchors in existing order and
  directions, and returns the first source-closed clockwise ring with that
  anchor. Generated closures from retried anchors remain ineligible; the saved
  candidate is never overwritten and is returned only if no source-closed ring
  exists. Result shape, one-ring-per-component and walker untouched.
- `scripts/check_k95_anchor.ps1` e1 grew U(-1.0,2.0), V(-1.0,3.0) and edges
  A-U, U-V; e5 adds their reversed insertion order. Existing components, CDEF
  expectation, provenance, endpoint, flat and reversal controls are unchanged.

## Graph limits

- `impact cp-dap-trace-pick --direction upstream` returned
  `Target not found; risk UNKNOWN` (AutoLISP unsupported). Text callers confirmed:
  runner → `pick`; `pick` ← `bucket-job` ← `trace-jobs` ← `cp-bo-run` (boundary.lsp).
- `detect-changes --scope all` before commit: 3 files, 3 symbols (README
  sections), risk low, 0 processes, not partial/truncated. AutoLISP symbols are
  not covered by the index.

## Parent verification on actual drawing sources

Read-only native checks on `TN_KM35-KM40_  TKKTPD.dwg` used the current ordered Bo K95 layers. No drawing entity was created, modified, deleted or saved. Diagnostic/GUI variables were dynamically localized, and document identity/count/Saved/layer/OSMODE/CMDECHO/UNDOCTL/view guards passed.

- C53: 18 real sources, 122 noded atoms. The corrected selector returns the 9-vertex source-closed shoulder ring (signed area about -0.0707347), not the generated far-upper-left ring (about -2.60542). The right ring remains source-closed, 37 vertices, about -22.2359.
- Production job computation: decoded the actual registration markers through `cp-reg-marks`/`cp-reg-recs`, built the normal four-field station row with the real axis, and ran `cp-dap-trace-jobs` on the real source records. A dynamically localized test zone admitted the known station/source records; this is not a reconstruction of the user's previous GUI crossing. Result: **C53-COMPUTED-JOBS=PASS**, exactly two `566_LOPDAP` jobs with 9 and 37 real atoms, both without generated closure. Bad old contour `296C681` is absent from computed jobs; the right job matches existing `296C682`.
- H5: the real 18-source/118-atom calculation still gives source-closed left/right rings with 9/39 vertices and signed areas about -0.392102/-17.4522, preserving the prior fix. This run does not claim a match against the old H5 output handle, which may have been removed by the user.
- Final native runner: `NATIVE-K95-ANCHOR=PASS; CAD-STATE=UNCHANGED`. All nine offline source-contract checks also pass. LSP bytes: exactly one BOM, 273 CRLF and 273 LF. Loader, topology, GUI, inputs, boundary lifecycle and low-line code are unchanged from baseline.

Temporary local evidence, not committed CAD dumps:
- Actual C53 production jobs: `%TEMP%/h566-pmx-9fe0fcae337346c098429f78e23681a8.txt`.
- Actual C53 selector: `%TEMP%/h566-pmx-1353c3999eba468dbc4e4102fbfcf7ed.txt`.
- Actual H5: `%TEMP%/h566-h5-probe-e9b4f7832f3d44ce80688abd0a3e9907.txt`.
- Final native regression: `%TEMP%/h566-k95-anchor-42f621fc3c144b1db65765260d57c5e3/result.txt`.

An initial production-job diagnostic had an incomplete two-field station row and returned no jobs; this was a probe defect, not counted as PASS. Using the actual four-field contract (centre, registration, station text, axis) gave the successful result above. No production ownership/lifecycle code was changed to accommodate the probe.

## Pending (not claimed)
- GUI Bo K95 generation, rerun deduplication, one-U Undo and cancel/error
  restoration remain PENDING until run on an authorized disposable copy.
- Preexisting bad output 296C681 must be removed manually by the user; this
  run never deletes it.
