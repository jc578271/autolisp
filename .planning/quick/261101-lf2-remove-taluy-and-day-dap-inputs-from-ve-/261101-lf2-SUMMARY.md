---
phase: quick-261101-lf2
plan: "01"
subsystem: drawing-inputs
tags: [autolisp, dap, k95, gui, settings, deletion]
status: complete
requirements: [SAFE-01, SAFE-02, SAFE-03, TEST-01]
commits: 3
commit_hashes: [898b9d3, 2ffc568, a05baef]
plan_head_before: 3330cdf4ddc91bb91e8f531dccd5efe8f2ddbde0
plan_head_after: a05baef97d0470ebeef981671b8e11cc48edca8c
actuals:
  tokens: 22028
  tasks: 3
  commits: 3
metrics:
  duration: "single session"
  completed: 2026-11-01
---

# Quick 261101-lf2: remove Taluy and Đáy đắp inputs and their exclusive logic

## One-liner

Vẽ hình now exposes only Nối nét thấp, K98 and Bo K95; both retired fields are
purged from live state/settings, Bo K95 picks the first valid clockwise walk
without a role veto, and the exclusive 29-function source-pair pipeline is gone
while shared K98/CPDG/DAP helpers, the 46-module manifest and the Undo lifecycle
stay intact.

## Commits

| Commit | Scope |
|---|---|
| `898b9d3` | DCL rows, PLD bindings/fills, active key registries, `gui-seed` purge, snapshot compatibility acceptance, offline checker |
| `2ffc568` | Bo K95 role-veto removal, two classifier deletions, orphan comment, DAP docs and line counts |
| `a05baef` | `cp-bo-run` unreachable DAP branches, 27 legacy helpers, comment-only `dap-audit.lsp`, README/Native notes |

## A. Code changes

### Task 1 — UI, state and settings

- `src/hoang_566.dcl`: removed the `Taluy` and `Đáy đắp` rows (`f_taluy`,
  `f_daydap`). The drawing page keeps exactly `f_noinet`, `f_k98`, `f_bok95`
  and the seven operation buttons.
- `src/screens/pld.lsp`: removed the two `action_tile` registrations and two
  `gui-lay-count-fill` calls; all retained routes and the eight `gui-op` slugs
  are unchanged.
- `src/inputs/keys.lsp`: removed both labels from `gui-common-keys` and
  `gui-multi-keys`; `gui-seed` now filters every duplicate association for
  `Taluy`/`Đáy đắp` (and the existing retired roles) out of `*GUI-LAY*`, and
  every retired-label association out of `*GUI-ROWS*`, with a `listp` guard.
- `src/screens/snapshot.lsp`: `gui-snap-ok` accepts well-formed historical
  `Taluy`/`Đáy đắp` values only as discardable data. Save/load still enumerate
  `gui-common-keys`, so the keys are omitted from the next save and ignored on
  load; malformed/duplicate/unknown rejection and the station-conflict save
  guard are untouched.

### Task 2 — Bo K95

- `src/functions/dap-trace.lsp`: `cp-dap-trace-bucket-job` no longer reads
  `gui-lay-get "Taluy"` and no longer calls the fill-side classifier. Both
  canonical directions are still tried in canonical order; the first successful
  clockwise walk is assigned to `picked` unchanged.
- `src/functions/dap-topology.lsp`: deleted `cp-dap-trace-fill-side` and
  `cp-dap-trace-taluy-p`. All walk/anchor/noding/simple-ring/closure helpers
  remain.
- `src/functions/k98-layers.lsp`: deleted only the obsolete trailing
  `cp-dap-items`/bottom-list comment; no function body changed.

### Task 3 — Exclusive legacy pipeline

- `src/actions/boundary.lsp`: inside the `not-DAP` loop, removed the unreachable
  DAP alternatives (`cp-dap-taken`, `cp-dap-pt`, `cp-dap-view-box`,
  `cp-dap-accept`, `cp-dap-set-print`), request-view snapshot, timers that could
  only run under `kind = "DAP"`, and the unused locals `bottomlays`, `daplast`,
  `dapbox`, `dapnoview`, `dapview`. Native path now uses `cp-pocket`,
  `cp-zoom-pt` and `cp-bo-one` directly. The standalone live DAP loop,
  `dapfail`, `cp-undo-ready`/`cp-undo-close`, CLAYER/OSMODE/CMDECHO/HPGAPTOL
  restoration and busy-host checks are preserved. The no-jobs DAP reason now
  says "đọc được trạm/quyền sở hữu nguồn K95" instead of the retired Taluy
  bottom wording.
- `src/functions/dap-jobs.lsp`: deleted `cp-dap-items`, `cp-dap-bottom-recs`,
  `cp-dap-hit`, `cp-dap-bottom-hit`, `cp-dap-jobs`, `cp-dap-pt`,
  `cp-dap-audit-xyz`, `cp-dap-audit-result`, `cp-dap-audit-end`. Kept
  `cp-dap-owner-p`, `cp-dap-point-p`, `cp-dap-tag`, `cp-seg-pairs`, `cp-ray-at`,
  `cp-item-dist`, `cp-pocket`, `cp-dap-audit-points` with unchanged bodies and
  signatures; only the `cp-dap-tag` comment wording changed.
- `src/functions/boundary-records.lsp`: deleted `cp-dap-span`, `cp-dap-covers`,
  `cp-dap-valid`, `cp-dap-accept`, `cp-dap-taken`. Kept `cp-dap-path`, all
  CPDG/K98/output helpers, `cp-fix-demo` and its startup guard.
- `src/functions/dap-audit.lsp`: now BOM/CRLF comment-only compatibility content.
  The manifest still loads it and defines nothing.
- `src/hoang_566.lsp` unchanged: all 46 module paths and their order remain.
- `README.md`, `docs/autolisp.md`: three retained drawing inputs, no role
  classification promise, first-valid-clockwise selection, historical settings
  discard, corrected module/line facts, the one real offline command, and the
  obsolete `cp-dap-pt` note removed. Historical benchmark results were left
  alone.

## B. Intentional behavior change

Bo K95 no longer classifies a selected walk as fill/cut by the retired `Taluy`
role, and no longer rejects a clockwise walk with
`taluy-khong-xac-dinh-phia-dap`. Selection now depends only on the ordered Bo K95
layers, the two canonical anchor directions and the first successful clockwise
walk. No replacement input, inferred role or extra gap tolerance was added.

## C. Removed symbols

- 27 exclusive legacy definitions: the nine `dap-jobs`, five
  `boundary-records` and thirteen `dap-audit` names enumerated in the plan's
  `LEGACY_27`.
- 2 role classifiers: `cp-dap-trace-fill-side`, `cp-dap-trace-taluy-p`.
- No symbol renames were performed.

## D. Offline verification (static checks only)

RED on baseline `3330cdf` before source edits:

```text
python -I -X utf8 scripts/check_drawing_inputs.py --inputs-only
AssertionError: DCL still declares f_taluy                      (exit 1)

python -I -X utf8 scripts/check_drawing_inputs.py --live-only
AssertionError: cp-dap-trace-fill-side still defined or called    (exit 1)

direct full-group calls on baseline:
check_legacy_removed -> cp-dap-items still referenced
check_dispatch_and_safety -> cp-bo-run still calls cp-dap-pt
```

GREEN after all three tasks:

```text
python -I -X utf8 scripts/check_drawing_inputs.py
PASS: inputs offline source-contract checks
PASS: live offline source-contract checks
PASS: full offline source-contract checks
PASS: 9 offline checks, no AutoCAD/DWG execution   (exit 0)

python -I -X utf8 scripts/check_drawing_inputs.py --inputs-only
PASS: 4 offline checks                              (exit 0)

python -I -X utf8 scripts/check_drawing_inputs.py --live-only
PASS: 1 offline check                               (exit 0)

git diff --check 3330cdf4ddc91bb91e8f531dccd5efe8f2ddbde0..HEAD
exit 0

git diff --exit-code 3330cdf4ddc91bb91e8f531dccd5efe8f2ddbde0..HEAD -- \
  src/hoang_566.lsp src/screens/main.lsp src/screens/conflict.lsp \
  src/inputs/layers.lsp src/screens/layers.lsp src/functions/lowline-run.lsp \
  src/actions/danhcap.lsp src/actions/bienk98.lsp src/actions/dongtk.lsp
exit 0
```

Parent verification reran the full checker, whitespace check and preservation
diff successfully. An additional baseline comparison confirmed all 20 retained
shared helper forms in `dap-jobs.lsp` and `boundary-records.lsp` are unchanged.

The script checks: retired DCL keys/actions/fills, exact retained fields and
seven buttons, active allowlists, seed purge of both globals, snapshot
compatibility wiring, all 29 removed definitions/references, shared helper
definitions and caller links, live/native dispatch, Undo/CLAYER/readback guards,
46 unique existing manifest paths, sole `c:H566`, and one BOM/CRLF-only plus
balanced forms for every `src/` LSP/DCL file. It uses only the Python standard
library and runs with `python -I -X utf8`.

## E. Graph gate and limitations

`node .gitnexus/run.cjs context/impact` was run before editing for every
changed/deleted symbol. Every result was `Symbol/Target not found`,
`risk: UNKNOWN`: AutoLISP functions are not in the 82-symbol graph and there are
zero indexed flows. This is not evidence of dead code; all removals were
confirmed by literal search and caller reading instead. `detect-changes --scope
all` reported no indexed code symbols overlap (README sections only after doc
edits; 4 files / 0 symbols for the source hunk) and zero affected processes. It
was not partial/truncated, but zero AutoLISP coverage means it cannot certify
drawing behavior. The final whole-run diff (`3330cdf..HEAD`) and the offline
script were used as the real contract checks.

## F. Native status: PENDING

Native tests were not run, so no native claim is made. The parent's read-only
Civil 3D MCP availability probe failed to connect to `localhost:8080`. No user's
DWG or persisted environment settings were modified. Still pending:

- APPLOAD all 46 modules, confirm the comment-only `dap-audit.lsp` loads without
  error, H566 opens all pages, and Vẽ hình shows exactly three layer fields.
- Historical snapshot acceptance/discard and duplicate in-memory purge in
  `gui-seed`; malformed/duplicate/unknown rejection and unresolved station
  conflict behavior.
- Bo K95 identical contour irrespective of the two discarded historical values,
  green `566_LOPDAP`, no duplicate, source/pre-run preservation.
- One-U removal of only the run's results; CPDG/K98/low-line/dóng TK smoke.

Offline PASS does not establish drawing safety, native geometry or Undo
acceptance.

## G. Issues and deviations

- No plan deviations. No package installs, no new public command, no manifest or
  loader edit, no worktree/branch change.
- Two `git diff --check` "new blank line at EOF" findings from Edit deletions
  (`k98-layers.lsp`, `dap-jobs.lsp`) were corrected by removing the extra final
  CRLF; both files still end with one newline.
- `scripts/check_drawing_inputs.py` is 348 lines, slightly above the 300-line
  target, because it covers all three task groups plus encoding and manifest
  contracts in one dependency-free file.

## Self-Check: PASSED

- `scripts/check_drawing_inputs.py`: present and green.
- `898b9d3`, `2ffc568`, `a05baef`: present and ancestors of `HEAD`.
- Planning artifacts remain uncommitted for the parent workflow.
