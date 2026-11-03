---
status: complete
quick_id: 261103-qkf
date: 2026-11-03
committed: false
desktop_uat: pending
---

# Đường hoàn thiện

Implemented the independent multi-layer field and dedicated button in H566 > Vẽ hình. The existing source-connected left-to-right walk now supports a locally scoped clockwise sweep from the reverse incoming heading. Finish output uses `H566_duonghoanthien`, red ACI 1, with ByLayer entities. Existing low-line remains CCW on `H566_noinetthap`, green ACI 3. Geometry, selection, output construction and owned Undo lifecycle are shared; existing helper signatures and loader/public command are preserved.

## Scope

- `src/functions/trim-repair.lsp`: switch angular subtraction only for the local CW mode.
- `src/functions/lowline-run.lsp`: explicit-layer writer with the existing low-line compatibility wrapper.
- `src/actions/danhcap.lsp`: shared action, independent input/output specifications, owned Undo guards.
- `src/inputs/keys.lsp`, `src/screens/pld.lsp`, `src/hoang_566.dcl`: field, list/settings registry and dedicated operation wiring.
- `scripts/check_finish_line.py`: production AutoLISP and source-contract regression entry point.

## Verification actually run

Coordinator reran successfully:

```text
python -B scripts/check_finish_line.py --native
  Native production LISP: PASS 42
  PASS offline source/format contracts
python -B scripts/check_drawing_inputs.py
  PASS 9 offline source-contract checks
python -B scripts/check_legacy_source.py
  PASS portable source literals
git diff --check
  PASS
```

Native evidence: `C:/Users/ngleh/AppData/Local/Temp/h566-finish-check-zi5z3al1/`.

Native checks cover the CW/CCW branches, reverse-heading origin, angle wrap/tie behavior, reversed sources, disconnected components, direct-edge proof, unchanged low-line demos, open output vertices/ByLayer/source preservation/CLAYER, literal GUI callback requests, independent multi-layer dedup/count and snapshot round-trip/clear. Source checks verify wiring, color specifications, format and safety guards. Native execution used an isolated Core Console drawing, not the user's live desktop drawing. Exactly one UTF-8 BOM and CRLF are retained in all edited runtime files.

## Graph limits

Symbol impacts are UNKNOWN/unindexed; the index is stale and does not resolve AutoLISP calls. File impact for `danhcap.lsp` returned LOW/zero resolved callers and processes, which is not evidence of no runtime consumers. Text confirmed `c:H566 -> gui-op -> h566-op-danhcap / h566-op-duonghoanthien -> tb-trace-run -> tb-low-paths -> tb-low-one -> tb-walk -> tb-best`, plus the common/multi key registries feeding the existing layer-list/snapshot paths. Final `detect_changes(scope: all)` saw seven tracked changed files, but zero indexed changed symbols/affected processes; this is incomplete symbol coverage, not a clean blast-radius verdict.

## Pending acceptance

Desktop DCL interaction/layout, actual ActiveX normalization of an existing destination with stale TrueColor, cancellation/foreign-group safety and whole-operation one-U restoration remain PENDING UAT on a disposable real AutoCAD fixture. The automated results do not establish those behaviors on the user's actual drawing or older AutoCAD version.

No commits, staging or branch changes were made. The user's pre-existing `.planning/STATE.md` modification was preserved; it was not updated for this uncommitted task. No DWG was saved and no live desktop drawing was contacted.
