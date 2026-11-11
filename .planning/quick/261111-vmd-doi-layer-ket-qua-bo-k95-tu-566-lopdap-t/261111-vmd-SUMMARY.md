---
phase: quick-261111-vmd
plan: "01"
subsystem: drawing-output
tags: [AutoLISP, Bo-K95, layer-name]
status: complete
requirements-completed: [QUICK-261111-vmd]
plan_head_before: b548ee4d4141993995461cae841017aa9eb3d09c
plan_head_after: 541f339
actuals:
  tasks: 2
  commits: 1
key-files:
  modified:
    - src/utils/entities.lsp
    - src/functions/geometry-boundary.lsp
    - src/functions/dap-trace.lsp
    - src/actions/boundary.lsp
    - src/functions/boundary-records.lsp
    - README.md
completed: 2026-11-11
---

# Quick 261111-vmd: Bo K95 output layer rename

## Delivered

Exactly eight runtime literals and one current README reference changed from `566_LOPDAP` to `H566_K95`. ACI3, geometry, job/ownership/readback/rerun logic, public command, manifest and UI remain unchanged. No alias, migration, new dependency, test framework or mock runtime was added. Historical documentation and existing DWG entities were not renamed.

## Implementation commit

`541f339` — `fix(quick-261111-vmd): rename K95 output layer to H566_K95`

Parent committed the verified six-file implementation on `fix/quick-261111-vmd-k95-layer` after native acceptance and graph-change analysis. Executor staged/committed nothing; this parent action supersedes its pending-native handoff. No push.

## Static and graph verification

- Exact comparison with Git HEAD-before bytes, normalizing only expected Git-LF blobs to checkout CRLF, proved no code changes beyond the eight literal substitutions.
- All five edited LSP files retain exactly one UTF-8 BOM and CRLF. `git diff --check` passed; README has exactly one substitution.
- CLI index refreshed: 229 nodes,405 edges,20 flows; analyzer reported incomplete process extraction.
- All seven function impacts and five file impacts were UNKNOWN; exact source searches confirmed relevant caller sets. No HIGH/CRITICAL verdict appeared, but UNKNOWN was not treated as low.
- Pre-commit `detect-changes --scope all` returned six files/two Markdown section symbols and low risk. It did NOT cover the AutoLISP symbols; zero affected processes is not an all-clear. Native testing and literal-only diff provide the behavioral evidence.

## Actual AutoCAD desktop acceptance

AutoCAD2025, actual DWG `D:/projects/kcs-tool/workspaces/4. tra_linh/TNTK-DDTL/08_DTL_VNR_B=22m_Km121+000-Km123+861_V4(Chinh DD CT).dwg`, CT9 cọc1 KM121+015.51. Drawing identity, idle state and owned-Undo readiness confirmed before mutations. Reloaded all47 modules successfully. Used the actual public H566 command and real DCL bo k95 button, corners(423440,2526088)-(423515,2526120), then repeated the same GUI operation.

| Output handle | Native type | Layer | ACI | Closed | Native area m2 |
|---|---|---|---|---|---|
| A7CB8B | LWPOLYLINE | H566_K95 | 3 | yes | 35.7982359487 |
| A7CB8C | LWPOLYLINE | H566_K95 | 3 | yes | 55.9161613311 |

Native total91.7143972798 m2 matches the previously measured geometry. After repeat, the exact same two output handles/properties remained, and zero additional entities were created. Full native DXF+XDATA comparison confirmed all4911 pre-run source/old-output snapshots unchanged. Both existing566_LOPDAP outputs were retained unchanged. CLAYER0 and UNDOCTL53 before/after; owned group bit8 cleared. No source edit/deletion, old-result migration, save command, mock/stub/synthetic fixture or Core Console substitution.

Evidence in `C:/Users/ngleh/AppData/Local/Temp/`: `h566-vmd-before.txt`, `h566-vmd-first.txt`, `h566-vmd-repeat.txt`. Scripts only controlled/read actual AutoCAD desktop: `h566-k95-desktop-control-20261111.ps1`, `h566-vmd-snapshot.lsp`, `h566-vmd-readback.lsp`.

## Scope and limits

Existing old-layer results remain on566_LOPDAP; only newly generated results useH566_K95. New-target repeated-run suppression is verified; no old-to-new layer migration was requested or performed. Other stations, CPDG/K98 and XCP UI operations were not retested. Verification does not claim broader regression acceptance.
