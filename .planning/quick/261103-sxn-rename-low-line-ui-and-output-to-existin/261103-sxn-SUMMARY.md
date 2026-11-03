---
status: complete
quick_id: 261103-sxn
date: 2026-11-03
committed: false
desktop_uat: pending
---

# Đường hiện trạng

Changed the Vẽ hình input and button titles from Nối nét thấp to Đường hiện trạng, with canonical saved key supplied by the existing `tb-noi-lab` helper. New output and the compatible writer wrapper target `H566_duonghientrang`, green ACI 3. Existing CCW geometry, helper names, GUI IDs, shared lifecycle and Đường hoàn thiện remain unchanged. Existing DWG layers/entities were not renamed or modified.

Saved and live old-key selections migrate to the new canonical key. Snapshot validation is retained; a present canonical value or explicit nil wins over the old alias regardless of entry order. Other settings survive migration.

Changed seven runtime files (`screens/main`, `hoang_566.dcl`, `screens/pld`, `actions/danhcap`, `functions/lowline-run`, `inputs/keys`, `screens/snapshot`) and updated the three existing checkers (`check_finish_line.py`, `check_drawing_inputs.py`, `check_legacy_source.py`).

## Verification actually rerun by coordinator

- `python -B scripts/check_finish_line.py --native`: PASS 55 native checks and offline contracts. Evidence: `C:/Users/ngleh/AppData/Local/Temp/h566-finish-check-f7x2t1mp/`.
- `python -B scripts/check_drawing_inputs.py`: PASS 9 offline source-contract checks.
- `python -B scripts/check_legacy_source.py`: PASS portable literals/encoding.
- `git diff --check`: PASS.
- Runtime files retain one UTF-8 BOM and CRLF. Geometry and lifecycle code have no algorithm changes.

GitNexus impacts for AutoLISP symbols remain UNKNOWN/unindexed; no resolved callers/processes is not an all-clear. Text references confirmed the shared label's GUI/list/snapshot consumers, action output specification and writer wrapper. Pre-edit risk limitations were reported.

Native tests used an isolated disposable Core Console document, not the user's live drawing. Desktop title/layout, migrated selection appearance, actual green output and one-U acceptance remain pending real AutoCAD UAT. No staging, commits, branch, STATE/config edits, dependency installs or live desktop drawing access.
