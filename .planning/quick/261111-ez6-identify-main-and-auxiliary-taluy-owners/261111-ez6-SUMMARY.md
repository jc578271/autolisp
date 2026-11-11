---
phase: quick-261111-ez6
plan: "01"
status: incomplete
date: 2026-11-11
files_modified:
  - src/actions/xoacongtrinhphu.lsp
commits: []
---

# Taluy ownership: native separation verified; repeat-Undo gate still open

## Outcome

The requested ownership correction is implemented and directly verified through real AutoCAD desktop H566/DCL at both supplied stations. Main Taluy is retained and positively auxiliary Taluy is erased, rather than protecting every slope. The complete plan is **not marked complete**: one native U immediately after an empty repeat did not restore the earlier erase batch. A separate single nonempty cleanup at each station was restored completely by one U. These are distinct observations, not one passing repeat/Undo sequence.

No staging, commits, worktrees, project clones, mock/stub/fake-runtime tests, synthetic drawing fixtures or Core Console runs. All existing user changes remain in place.

## Implementation

Only implementation file: `src/actions/xoacongtrinhphu.lsp`.

- Collect actual `Ranh Trai` / `Ranh Phai` geometry from the already captured native window as read-only witnesses. Layer roles admit evidence, not MAIN/AUX ownership or erase authority.
- Freeze original non-Taluy BODY owners before examining slopes. Registration identifies KEEP owners; existing positively detached BODY components provide AUX anchors. Protected/multiple/unknown owners do not authorize erasure.
- Label a ditch component only when it touches exactly one unprotected frozen BODY owner. Resolve each entire Taluy by direct BODY contact and/or such a ditch. Never transfer ownership through another Taluy, even at a shared tip.
- Native-valid zero-length ditches are sealed witnesses with no edges, not invented bridges or whole-run errors.
- Append witness/policy evidence at proof position 10 without changing positions 0..9. Re-observe native membership, snapshots, layer states and input policy before/inside deletion, after deletion, and after rollback. Witnesses cannot enter the erase set.
- Preserve existing original-source boundary/marker guards, registered headers, exact preview/erase authority, owned Undo and state restoration. No tolerance increase or new command/GUI field. Build label unchanged.
- Guard the new diagnostic sort against an empty ditch list; native `acad_strlsort nil` otherwise printed an unwanted Usage line. This final one-line adjustment changes diagnostics only.

Final source SHA256: `7b9b1b8fa25ba4273698cb3d398060a6b04ded3285af99ccd5f4d3f7b7643e37`.

### Impact/callers

GitNexus context/upstream impact for the production AutoLISP symbols remained NOT FOUND / `risk: UNKNOWN`; this is unresolved graph coverage, **not LOW risk**. The earlier executor performed the required impact calls before implementation. Parent repeated `impact(xcp-components, upstream)` before the diagnostic adjustment. Source corroboration finds one loaded caller in `h566-op-xoacongtrinhphu`; the other match belongs to the pre-existing unloaded `xoacongtrinhphu copy.lsp` and was not edited. The source-derived flow is H566 -> gui-op -> action -> ownership -> preview -> fresh validation -> native erase/readback. Graph-derived callers/process coverage is unavailable. No commit was made, so no pre-commit graph gate is claimed.

## Real desktop scope

- AutoCAD 2025, `25.0s (LMS Tech)`, native COM readback plus actual keyboard/mouse H566 and DCL interaction.
- Original: `D:/projects/kcs-tool/workspaces/4. tra_linh/TNTK-DDTL/08_DTL_VNR_B=22m_Km121+000-Km123+861_V4(Chinh DD CT).dwg`.
- Authorized disposable actual-saved-DWG copy opened read-only: `C:/Users/ngleh/AppData/Local/Temp/h566-xcp-dwg-read-9c8edbf3910c48afab1dd71c42ff4d86/saved-input.dwg`.
- Pristine ModelSpace count: 248366. Before each run: intended read-only drawing, idle host, CMDACTIVE 0, no foreign Undo group. No DWG saved.
- Evidence root for filenames below: `C:/Users/ngleh/AppData/Local/Temp/h566-xcp-desktop-20261111/`.

## CT9 / Cọc 9 / KM121+052.83

Window `(423430,2525076,0)` -> `(423553,2525122,0)`, WCS-aligned UCS; opening view center `(423489,2525099,0)`, height 60. Native baseline 1384 entities; `stake9-full-baseline.json` includes native metrics for 74 polylines.

- KEEP main Taluy: `260EAB`, `260EAC`; main header `681A53` and its registered column retained.
- AUX slopes erased: DG121-1 `4EA98F`, `4EA990`; RG121-1 `8EE77E`, `8EE77F`; CM121-1 `81E41C`, `81E41E`; CM121-2 `A1D4AC`, `A1D4AD`.
- Zero-length ditch witnesses `81E41B`, `81E41D`, `A1D0D1`, `A1D0D2` survive unchanged; the actual operation does not refuse them.
- Exactly 48 entities erased: 20 auxiliary body entities, 20 auxiliary header entities, 8 auxiliary Taluy. ModelSpace 248318. The independent expected set is the earlier native 40 body/header targets plus the eight separately located auxiliary slopes, not a new-classifier-generated oracle.
- Identical repeats: same 48 missing handles, no additional erasure/new entities, zero changed survivors.
- Native coordinates, area/length, closed/elevation/normal/bulges where recorded, layers, colors, text and all-app XData unchanged for survivors.
- Same-session full native DXF comparison before/after an instrumented repeat: all 1336 survivors byte-identical, including native owner/reference data. Baseline and after contain the same 1384 handle rows.
- Separate single-run final-source U: all 48 restored; ModelSpace 248366, zero missing handles and zero changed native properties/metrics; CLAYER 0, OSMODE 0, CMDECHO 1, UNDOCTL 53, idle.

Artifacts: `stake9-expected-native.json`, `stake9-owner-after.json`, `stake9-owner-repeat.json`, `stake9-final-same-session-repeat.json`, `stake9-final-single-undo.json`, `stake9-owner-current-dxf-before.sexp`, `stake9-owner-current-dxf-after-repeat.sexp`.

## CT9 / Cọc 21 / KM121+320.00

### Complete-source scope

Window `(423315,2520935,0)` -> `(423550,2521050,0)`; center `(423432.5,2520992.5,0)`, height 140. Native baseline `stake21-full-baseline.json`: 1498 entities, including complete long slopes.

- KEEP main `5D2636` via ditch `869A45` to main BODY, and main `260FA6` via `869A46`.
- AUX `4EE8E4` through direct auxiliary BODY contact, and AUX `5EA220` through ditch `8E974F`.
- Shared tip of `260FA6` / `4EE8E4` does not transfer ownership. Their shared RD_TALUS payload is not an ownership discriminator.
- All three ditch witnesses and main registered header `6A4186` survive unchanged.
- Exactly 17 erased: 10 auxiliary body entities, 5 auxiliary header entities, 2 auxiliary Taluy. ModelSpace 248349. Identical repeat remains exactly -17, no creation/additional erasure.
- Final-source full native survivor metrics/properties unchanged. Before/after native full-DXF comparison: exactly 17 nil/erased records, all 1481 survivors byte-identical.
- Separate single nonempty final-source run: one native U restores every entity and recorded property/metric, ModelSpace 248366, CLAYER 0, OSMODE 0, CMDECHO 1, UNDOCTL 53, idle.

Artifacts: `stake21-final-pristine.json`, `stake21-final-after.json`, `stake21-final-repeat.json`, `stake21-final-before-single-undo.json`, `stake21-final-single-undo.json`, `stake21-final-dxf-before.sexp`, `stake21-final-dxf-after-repeat.sexp`. Actual final repeat/owner log screenshot: `C:/Users/ngleh/AppData/Local/Temp/h566-xcp-final-owner-repeat-log.png`.

### Original narrow/clipped scope

Window `(423394,2520943,0)` -> `(423556,2521009,0)`.

- Exactly 16 erased; `4EE8E4` is positively AUX and erased.
- Main `260FA6` / `5D2636` survive. Auxiliary long `5EA220` also survives because it extends outside this window; this is required whole-source protection, not unresolved ownership being treated as main.
- Ditches and main header survive; coordinates/layers/colors/text/XData unchanged. This pre-Undo report explicitly skipped metric method calls.
- One native U restores all 16. Subsequent full-metric native comparison returns zero missing/changed entities and pristine ModelSpace count.

Artifacts: `stake21-final-narrow-after.json` (`NativeMetricsChecked=false`), `stake21-final-narrow-undo.json` (`NativeMetricsChecked=true`).

## Remaining native Undo limitation — not PASS

After the cleanup was immediately repeated with no AUX targets, one U did **not** restore the preceding deletion. Native command history showed a `(Lisp Expression) GROUP`, and CMDECHO became 0. This also reproduced with no intervening geometry-metric queries and with both operations inside the same H566 invocation: `stake9-final-uninstrumented-repeat-undo.json` still reports 48 deleted. Do not attribute it solely to instrumentation. Separate single-operation U succeeds at both stations as documented above.

The no-op action has `status=none` and never enters its own erase/StartUndoMark branch. Existing GUI window capture still performs zoom/CMDECHO changes; these are a possible source of intervening native history, but the exact cause has not been established. No shared GUI/Undo refactor or automatic U of unowned history was attempted. Task 2's strict one-U-after-repeat gate remains open. Failed reports are retained, not overwritten or relabelled GREEN.

Other untested branches: actual multi-owner ambiguity and late witness/policy changes during a batch; other drawings/AutoCAD versions. No artificial source mutation or fixture was created to claim coverage.

## Original-document safety and automation correction

A reset attempt closed the disposable test document, then failed to reopen it. A non-fail-fast shell chain nevertheless sent H566/window input to the now-active original document. This was not an authorized destructive-original test. The owned H566 dialog was closed immediately; observed original ModelSpace count stayed 248217, DBMOD stayed 53, CLAYER stayed 0 and UNDOCTL stayed 53. No count/DBMOD change was observed; there was no complete original property baseline to justify a stronger claim.

The temporary native controller now refuses keyboard/mouse input unless AutoCAD's active caption is exactly the read-only `saved-input.dwg` target. Multi-step shell operations use success chaining; close and reopen occur in separate verified steps, reacquiring COM. No user prior operation was blindly undone.

Final: disposable test drawing closed without saving; original view restored to checkpoint center `(423488.95894407074,2525108.8857883867,0)` and height `28.276839815854977`. Final action module loaded into the original without running cleanup there. Original remains 248217 entities, DBMOD 53, CLAYER 0, OSMODE 0, CMDECHO 0, UNDOCTL 53, CMDACTIVE 0, CMDNAMES empty, idle; only the two original user documents remain open. See `original-view-ownership2.json` and `original-restored-ownership-final.json`. No DWG saved.

## Static checks and preservation

- Quick static UTF-8 single-BOM / CRLF, parentheses and `git diff --check`: PASS on final source.
- Native-report assertions: exact main/aux/witness sets, repeat count/set equality, survivor properties/metrics, and separate single-run restoration PASS. The assertion explicitly reports the separate one-U-after-no-op failure rather than hiding it.
- Full historical text-contract checker was not run as a functional test: it pins the old classifier signature/shape and scans an unloaded backup. The user's already-modified checker was not weakened or edited.
- Final source diff against the pre-existing staged version: 198 additions / 55 deletions; source index was not changed.
- The earlier debug record describes the superseded blanket-protection workaround, not acceptance of this correction.
