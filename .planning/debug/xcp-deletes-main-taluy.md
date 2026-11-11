---
status: resolved
trigger: "trong ảnh [Image #21] [Image #22] lỗi xóa luôn taluy công trình chính trong phần xóa công trình phụ"
created: 2026-11-11
updated: 2026-11-11
superseded_by: ../quick/261111-ez6-identify-main-and-auxiliary-taluy-owners/261111-ez6-SUMMARY.md
---

> Historical workaround only. The user rejected blanket Taluy protection because it retained auxiliary slopes. The body/ditch ownership implementation and new case-9/case-21 desktop evidence are recorded in [quick 261111-ez6](../quick/261111-ez6-identify-main-and-auxiliary-taluy-owners/261111-ez6-SUMMARY.md). Its repeat-Undo acceptance gate remains open; this older resolved status is not completion of that request.

## Historical Focus (superseded)

hypothesis: Confirmed: absence of direct contact to configured retained-body geometry was incorrectly treated as positive auxiliary ownership of a Taluy source.
test: Reproduce through the real AutoCAD desktop H566 dialog, apply the conservative classifier guard, reload, run the same station, repeat, and verify Undo and native entity readback.
expecting: Main Taluy survives, proven auxiliary body/header entities are removed, and ambiguous Taluy is protected rather than guessed.
next_action: None for this safety fix. Automatic ownership resolution/removal of unproven auxiliary Taluy remains deliberately out of scope.

## Symptoms

expected: Xóa công trình phụ must not delete the main construction Taluy.
actual: Main CT9 Taluy was included in the auxiliary erase set.
reproduction: H566 > Vẽ hình > Xóa công trình phụ, CT9 / Cọc 21 / KM121+320.00, as supplied in screenshots/13.png and screenshots/14.png.

## Root Cause and Minimal Fix

- `xcp-components` classified a Taluy entity as `AUX` whenever it lacked direct contact with the fixed retained-body atom set; `xcp-preview` authorizes every AUX row for deletion.
- Native source evidence shows the main Taluy connects to the main body through ditch geometry on unconfigured `Ranh Trai` / `Ranh Phai` layers. That omission prevents direct configured-body contact; it does not establish auxiliary ownership.
- Main left Taluy `5D2636` meets ditch `869A45`; main right Taluy `260FA6` meets ditch `869A46`. The right main Taluy and auxiliary left Taluy `4EE8E4` both have `RD_TALUS { "0" }`, so that payload alone cannot distinguish ownership.
- Change only the no-contact Taluy fallback to `PROTECTED`, with the reason `Taluy ownership is unproven without retained body contact.` Add one explanatory comment. No tolerance changes, geometric bridging, global propagation, new commands, or automatic ditch-layer inclusion.
- Keep the existing build label unchanged, avoiding unrelated changes to pre-existing source-contract checks.
- Conservative limitation: unproven auxiliary Taluy is also retained. This is a safety fix, not a claim to have implemented complete auxiliary-Taluy ownership resolution.

## Impact and Change Boundaries

- GSD debug was started before writing. Work stayed in the existing checkout with `workflow.use_worktrees=false`; no worktrees, project clones, staging, or commits.
- GitNexus was refreshed by the debugger. Symbol context/impact for `xcp-components` and `h566-op-xoacongtrinhphu` still returned NOT FOUND / `risk: UNKNOWN`; production AutoLISP call edges are not represented. This is not a low-risk verdict or a complete process analysis.
- Text corroboration: the sole loaded `xcp-components` caller is `h566-op-xoacongtrinhphu`; public flow is H566 dialog → `gui-op` → action → classifier → preview → revalidation → deletion. The manifest loads `actions/xoacongtrinhphu.lsp`, not the existing `xoacongtrinhphu copy.lsp`.
- Preserve all pre-existing staged/unstaged changes, including screenshots, `scripts/check_drawing_inputs.py`, and the Build-8 registration/header optimization in the action module.
- The debug manager was stopped after its checkpoint/partial patch; parent inspected the resulting exact diff, completed the guard comment, removed the unrelated build-label edit, and completed real desktop verification. No concurrent repository writers remained.

## Direct AutoCAD Desktop Evidence

### Host, scope, and drawing safety

- AutoCAD 2025, version `25.0s (LMS Tech)`, native desktop via COM and real mouse/keyboard interaction; no Core Console and no simulated AutoCAD runtime.
- Original DWG: `D:/projects/kcs-tool/workspaces/4. tra_linh/TNTK-DDTL/08_DTL_VNR_B=22m_Km121+000-Km123+861_V4(Chinh DD CT).dwg`.
- Original was already post-deletion: 248253 ModelSpace entities, DBMOD 53, CLAYER `0`, UNDOCTL 53, CMDACTIVE 0. It was not edited or saved to reconstruct missing geometry.
- User explicitly approved a scoped real H566 test at CT9 / Cọc 21 / KM121+320.00, readback, and rollback without saving.
- Used a temporary copy of the actual saved DWG, opened read-only in AutoCAD desktop, to obtain intact real source data. This is a drawing-data copy, not project/worktree isolation or a fixture simulation.
- Test document: `C:/Users/ngleh/AppData/Local/Temp/h566-xcp-dwg-read-9c8edbf3910c48afab1dd71c42ff4d86/saved-input.dwg`.
- Verified idle/no other Undo group before mutation. Native H566 was started through keyboard, the actual DCL button was clicked, and the selected window was `(423394,2520943,0)` to `(423556,2521009,0)` in WCS-aligned UCS. Station header `6A4186` is `KM121+320.00`; adjacent main headers are `6A4188` / `6A4187`.
- Baseline: 248366 ModelSpace entities; 1377 scoped entities snapshotted by native COM, including handles, coordinates, layers, ACI colors, text and all-app XData.

### Before the fix

- Old classifier included main Taluy `260FA6` in its exact erase list. A wider same-station reproduction also erased main left `5D2636`.
- Native keyboard-started H566 erased 12 geometry + 5 auxiliary header entities in the narrow window, including main Taluy `260FA6`. Main registered header and pavement remained live.
- Native `_.U` restored all 17 erased entities; scoped comparison returned zero deleted entities and zero changed survivors. An earlier COM-started-command Undo attempt was not accepted as Undo verification; the keyboard-started case established the real lifecycle result.

### Final source after the fix

- Reloaded the final source and ran the actual H566/DCL operation on the same real station again after removing the unrelated build-label change.
- Actual final log: `KEEP=14 AUX=15 PROTECTED=4`, `geometry-deleted=10 header-deleted=5 geometry-remaining=18`, total 6.250 s.
- Main Taluy `5D2636` and `260FA6` survived with their geometry, layers, colors and XData unchanged. Both other unproven Taluy sources also survived.
- Deleted auxiliary geometry: `9D159F`, `9D159E`, `9D159D`, `9D159C`, `9D159B`, `9D159A`, `8E974D`, `8E974C`, `8E974B`, `8E974A`.
- Deleted auxiliary header entities: `8E6845`, `8E6844`, `8E6843`, `8E0EAA`, `8E0EA9` (DG121-1 / Cọc 21 / KM121+308.95). The main CT9 header remained unchanged.
- Native readback: ModelSpace 248351 (exactly -15); all scoped survivors unchanged; CLAYER `0`, UNDOCTL 53 (owned-group bit 8 clear), CMDACTIVE 0, CMDNAMES empty.
- Immediate same-window rerun of the same classifier: ModelSpace remained 248351, the deleted-handle set remained exactly the same 15, no additional erasures or new entities, zero changed survivors.
- Native area/length readback on four Taluy and four main K98 polylines matched restored-baseline metrics: area/length deltas zero, closed/elevation unchanged. A first uncast PowerShell equality assertion was discarded after native numeric readback demonstrated zero deltas; no geometry change was inferred from that instrumentation error.
- Final-source native `_.U` restored all 15 erased entities: ModelSpace 248366, zero missing scoped handles and zero changed survivors, CLAYER `0`, UNDOCTL 53, idle.
- Closed the temporary test drawing without saving; restored the original drawing/view; loaded the final action module into the original document without running deletion there. Original ModelSpace stayed 248253, DBMOD stayed 53, CLAYER `0`, UNDOCTL 53, CMDACTIVE 0. No DWG was saved and no user's prior Undo group was closed.

## Check Results and Artifacts

- Static: UTF-8 exactly one BOM, CRLF-only, balanced parentheses, `git diff --check`. No mock/stub/fake-runtime tests were created or run; the full historical offline checker was not used as drawing acceptance evidence.
- Native readback/controller scripts (real desktop API only): `C:/Users/ngleh/AppData/Local/Temp/h566-xcp-desktop-20261111/readback.ps1` and `ui.ps1`.
- Scoped native baseline: `saved-baseline.json`; final-source readback: `final-source-readback.json`; final native Undo: `final-undo-readback.json`; repeat comparison: `patched-repeat-baseline.json` / `patched-repeat-readback.json`; native metric comparison: `undo-geometry-metrics.json`, all in the same temporary artifact directory.
- Final actual command proof screenshot: `C:/Users/ngleh/AppData/Local/Temp/h566-xcp-final-proof-log.png`.
- Remaining untested: other stations, drawings and AutoCAD versions; automatic removal of protected/unproven auxiliary Taluy.

## Resolution

root_cause: Confirmed false-positive Taluy ownership inference from absence of configured retained-body contact.
fix: Fail closed as PROTECTED for no-contact/unproven Taluy, instead of authorizing erasure as AUX.
verification: Direct AutoCAD desktop H566/DCL reproduction, final-source readback, immediate repeat, native Undo, geometry metrics, and original-drawing preservation verified as detailed above.
files_changed: `src/actions/xoacongtrinhphu.lsp` (one fallback and one comment) and this debug record; preserve all pre-existing user changes.
