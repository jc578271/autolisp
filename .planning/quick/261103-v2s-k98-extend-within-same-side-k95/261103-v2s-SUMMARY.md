---
phase: quick-261103-v2s
plan: "01"
subsystem: k98-bottom-extension
tags: [autolisp, k98, k95, clipping, native-regression]
status: complete
key-files:
  created:
    - scripts/check_k98_k95.ps1
  modified:
    - src/functions/k98-side.lsp
    - src/actions/bienk98.lsp
decisions:
  - "Bottom extension reuses the exact Bo K95 DAP job pipeline (cp-cens-box -> cadr bc-gather -> cp-k98-only-in-circles -> cp-dap-trace-jobs) from the pre-run snapshot."
  - "Clipping is an interval partition of the finite EXTEND candidate; accepted intervals require a strict interior midpoint, the outward TK half-plane and exact station/space/plane ownership."
  - "Scratch floor copies never become output: they are tracked, read back, deleted idle, then validated clipped parts are created."
actuals:
  tasks: 2
  commits: 0
---

# Quick 261103-v2s: K98 bottom extension only inside same-side K95

Finite K98 bottom EXTEND candidates are now clipped to recognized same-station, same-space, same-plane K95 fill; disconnected interior intervals stay separate, and no fill or boundary-only contact produces a line. No commit was made.

## Status

Implementation and pure-geometry verification are complete. Actual EXTEND, entity publication, CLAYER and one-U acceptance are **not** exercised; GUI/Undo UAT remains pending on a user-authorized disposable drawing.

- No git add, commit, push or checkout.
- No STATE.md / ROADMAP.md edits.
- No dependencies, new public command, manifest, DCL, UI or sides-mode change.

## What changed

### `src/functions/k98-side.lsp`

- `kb-out-sides` now appends `(centre calibrated-TK-X source-record)` after the unchanged leading `(segments side)` fields. The sides branch still reads only the leading fields.
- `kb-bottom-plane` proves one source bottom's XY plane and elevation (LINE start Z, LWPOLYLINE 38, POLYLINE COM elevation); nil refuses.
- `kb-bottom-data` builds the bounded open output without layer side effects and preserves source DXF 67/410, elevation, XY normal and ACI 6. It does not reuse `tb-poly-data`, which drops drawing-space fields.
- `kb-k95-rings` runs the Bo K95 recognition path once per operation: ordered `(tb-lay-list (gui-lay-get "Bo K95"))`, `cp-cens-box`, second `bc-gather` result, `cp-k98-only-in-circles`, `cp-dap-trace-jobs`. It normalizes jobs to `(centre OwnerID z points)` using the anchor source's proved space; both diagnostic globals are dynamically local, so an error cannot erase an earlier K98 refusal. Invalid ownership discards the entire recognition result.
- `kb-bottom-copy` validates an extended scratch copy: LWPOLYLINE, H566_dayk98, ACI 6, no TrueColor, XY plane, source elevation, same drawing space, one fixed inner vertex, positive outward collinear movement. Returns 0 for unchanged, nil for untrustworthy.
- `kb-bottom-made` validates each emitted part against planned endpoints, layer, colour, plane, elevation and space.
- `kb-bottom-k95-parts (a b cen tx side sp z rings)` partitions the finite candidate by exact cuts (finite `inters`, collinear/endpoint contacts via `cp-dap-trace-on-segment`, TK-axis crossing), keeps only positive intervals whose midpoint is strictly inside an admitted ring and outward of the TK axis, and coalesces only intervals sharing an identical endpoint. No bridging, snapping, welding or min/max envelope.

### `src/actions/bienk98.lsp`

- Bottom branch computes K95 rings once, before any candidate entity. Missing layers, failed recognition, ambiguous ownership or no rings set a reason and create nothing (no unrestricted fallback).
- Stage one keeps the existing native `EXTEND` tokens/targeting on tracked scratch copies with source elevation.
- Stage two reads final two-vertex paths only when idle, obtains original-outer -> finite-extended endpoints, then deletes every scratch copy.
- Stage three clips and emits each accepted part as its own open `H566_dayk98` ACI 6 polyline with explicit elevation, reading each back before counting.
- Failure/error cleanup deletes only this run's tracked bottom scratch/parts while idle; the `*error*` handler does the same. The `"sides"` branch logic is unchanged.

### `scripts/check_k98_k95.ps1` (new)

Dependency-free PowerShell COM runner. Attaches to the existing idle AutoCAD, verifies drawing identity/count/Saved/CLAYER/OSMODE/CMDECHO/UNDOCTL/view/LISPSYS before and after, writes a unique temp result, retries transient COM readiness, and never opens/saves/switches/cancels/creates/erases or changes trust/LISPSYS. It loads only helper/action definitions (`entities`, `geometry-core`, `trim-select`, `trim-weld`, `dap-trace`, `k98-side`, `bienk98`); no action or `tb-poly-data` is executed. Source-contract checks also guard the nested EXTEND pair, string refusal reason and local bottom variables.

## Behavior covered natively (21 assertions)

Right-side partial fill with both candidate endpoints outside; no fill; opposite-side-only; wrong side sign; wrong station; wrong space; wrong elevation; mirrored left; disjoint regions; positive gap below the 1e-6 weld tolerance; concave re-entry; tangency at one vertex; collinear boundary contact; unchanged/zero-length candidate; overlapping rings (single output); reversed ring direction; reversed candidate direction; TK-axis clipping; same-side portion of an axis-crossing fill; pure output-DXF space/plane/color fields; nested EXTEND pair pick computation.

## Evidence

```
powershell.exe -NoProfile -NonInteractive -File scripts/check_k98_k95.ps1
NATIVE-K98-K95=PASS; CAD-STATE=UNCHANGED
  evidence=C:\Users\ngleh\AppData\Local\Temp\h566-k98-k95-eed7a93633ba44aba8e8ae19fa70aa4d\result.txt

powershell.exe -NoProfile -NonInteractive -File scripts/check_k95_anchor.ps1
NATIVE-K95-ANCHOR=PASS; CAD-STATE=UNCHANGED

python -I -X utf8 scripts/check_drawing_inputs.py
PASS: 9 offline checks, no AutoCAD/DWG execution

python -I -X utf8 scripts/check_legacy_source.py
PASS portable source literals; GUI/real older AutoCAD UAT not run
```

RED -> GREEN trace: before the helper existed the runner reported `ERROR: no function definition: KB-BOTTOM-K95-PARTS`; after implementation the same two tracer cases passed. A separate one-off load-only check of `src/actions/bienk98.lsp` reported `LOAD-BIENK98=PASS; CAD-STATE=UNCHANGED` (temp script removed).

Encoding: both modified LSP files keep one UTF-8 BOM, CRLF only, no tabs/trailing whitespace; all added literals are ASCII `\U+` escapes.

## Graph limitation

Upstream impact before edits for `kb-extend-run`, `kb-out-sides`, `kb-k95-rings`, `kb-bottom-copy`, `kb-bottom-made`: targets not found, `risk: UNKNOWN`, zero graph callers. Text confirms the two `h566-op-*` wrappers call `kb-extend-run`, and only its bottom path uses the new K95 helpers; `kb-out-sides` has only the bottom caller. The indexed processes are offline tooling flows, not this AutoLISP runtime. Post-change `detect_changes(scope=all)` saw two changed files but zero mapped symbols/processes; its low summary does not resolve the unsupported-symbol UNKNOWN. No commit was made.

## Pending (not claimed)

- Real `EXTEND`, entity creation/readback, CLAYER preservation and one-U behavior on a disposable drawing for absent/opposite/partial/disjoint/tangent fill.
- Smoke test of the unchanged side-extension button.
- The K95 recognition call is wired but was not exercised against the live drawing by the read-only runner; the existing `check_k95_anchor.ps1` remains the recognition control.

## Deviations

Integration follow-up fixed the nested end-selection pair, string-only missing-fill reason, local working variables, dynamic diagnostic restoration, fail-closed partial ownership, explicit output-space fields, verified scratch deletion and contributing-bottom counts. The runner gained two native data/selection assertions and source wiring checks. Both native runners and the two offline checks were rerun successfully afterward. The runner also retries a transient null `ActiveDocument`; all retries remain read-only and bounded.
