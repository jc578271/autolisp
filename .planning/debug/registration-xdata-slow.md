---
status: resolved
trigger: "H566 đăng ký lý trình chậm khoảng 20 giây ở DWG Trà Lĩnh nhưng nhanh ở DWG Thất Khê; dùng GSD fix"
created: 2026-11-10
updated: 2026-11-10
---

## Current Focus

bug_class: bohrbug (same-host/same-process measurements isolate deterministic native-read cost on the named drawing)
reasoning_checkpoint:
  hypothesis: `cp-reg-com-data`'s filtered native `(entget en '("H566REG"))` is the root cause of the slow stage because the exact helper takes 22,438ms across all 885 slow-DWG markers while direct VLA `GetXData` takes 46ms; the slow DWG has 422,271 registered applications versus 342 in the fast DWG, explaining the pathological native-entget scaling.
  confirming_evidence:
    - Exact current helper `cp-reg-com-data` measured 22,438ms on slow DWG across 885 entities, all carrying H566REG; coordinator saved every old return tuple before patching.
    - Native direct comparison: slow 23,391ms entget versus 46ms VLA; fast 31ms entget versus 47ms VLA. Across 6,990 relevant-layer entities, VLA GetXData is 141ms versus entget 177,187ms.
    - `h566-object` plus Handle reads all 885 in 15ms; direct `vlax-ename->vla-object` plus Handle takes 16ms, ruling out liveness/object acquisition.
  falsification_test: Coordinator reloads the changed reader and compares every one of the 885 live marker tuples with the saved old `cp-reg-com-data` results; any shape, group-code, value, point, or Unicode-string difference rejects the replacement.
  fix_rationale: Replace only `cp-reg-com-data`'s slow native filtered entget with VLA `GetXData`, normalize codes/values through existing `cp-reg-com-val`, and return the identical `(T app)` / `(T nil)` / nil contract; no marker selection, validation, ownership, or write path changes.
  blind_spots: AutoCAD2025 parity is measured/reported by coordinator, but older AutoCAD versions may still convert non-ASCII COM strings to `?`; missing/malformed XData/error cases and the registration's post-run duplicate behavior must remain protected.
  candidate_causes:
    - code: The shared `cp-reg-com-data` helper uses native filtered entget for each candidate instead of measured-fast COM XData.
    - data: The Trà Lĩnh drawing's database makes native XData entget take ~25ms/entity, while the Thất Khê drawing does not; same code/host isolates this as the amplifier.
    - environment: A different AutoCAD process/module version could explain it, but both DWGs were measured in the same AutoCAD2025 process with the same helper, so this branch is eliminated.
  and_gate: yes — the 23-second symptom requires the native-entget helper and slow-drawing database behavior together; the replacement removes that conjunction.
test: Change only `cp-reg-com-data`; compare all 885 returned tuples against coordinator's pre-patch saved values, then rerun existing H566 registration on both DWGs and verify duplicate ownership/readback.
expecting: Exact tuple parity, preserved source and owned-marker behavior, and slow-DWG registration time near the fast path; any mismatch or remaining slow scan refutes acceptance.
gitnexus_impact: `src/functions/registration-record.lsp` upstream impact = UNKNOWN (0 resolved callers, no HIGH/CRITICAL signal; no process mapped because AutoLISP symbols are unresolved). Repo-wide text search confirms `cp-reg-com-data` callers `cp-reg-com-ed` and `h566-read`; `cp-reg-com-ed` callers `cp-reg-marks`, `cp-reg-dot`, and `cp-reg-tag-put`. H566 path: `op_dangky` → `gui-op` → `h566-op-giuak98` → `cp-st-dongs` → `cp-reg-marks` → `cp-reg-com-ed` → `cp-reg-com-data`. No HIGH/CRITICAL graph warning was produced; UNKNOWN is reported, not treated as LOW.
next_action: None — final loop-free reader is verified on actual AutoCAD 2025 through H566 registration/rerun on both exact DWGs, all-marker native tuple parity, and isolated single-U restoration. Both drawings are idle and contain no test markers; no DWG was saved and no commit was made.
candidate_causes: code (`cp-reg-com-data` uses filtered native entget); data (slow drawing triggers severe native entget cost); environment/config (same AutoCAD2025 process and helper rules out host mismatch)
and_gate: yes — code reader choice and drawing-specific native-read cost co-occur; one change removes the expensive path..

## Symptoms

expected: Register one station quickly on either drawing, preserve source geometry, ownership, duplicate prevention, current layer and one owned Undo group.
actual: Slow DWG total 22.515s versus fast DWG total 0.610s; most difference is lay-XDATA-tho [GetXData].
errors: No reported error; both runs report one registered station.
timeline: Onset unknown; enough timing/reproduction evidence to investigate without another question.
reproduction: Load H566, choose station/guide/Text TK samples as needed, scan a region containing one station, run registration through the existing H566 dialog.
slow_dwg: D:/projects/kcs-tool/workspaces/4. tra_linh/TNTK-DDTL/08_DTL_VNR_B=22m_Km121+000-Km123+861_V4(Chinh DD CT).dwg
fast_dwg: D:/projects/kcs-tool/workspaces/2. that_khe/cpdg_updated/TN_KM35-KM40_  file chay BVTC 22m_ file chay 06102026.dwg
slow_timing: 885 marker candidates; selection 0.109s; names 0.000s; raw GetXData 21.875s; decode 0.016s; marker-read total 22.016s; registration total 22.515s.
fast_timing: 774 marker candidates; selection 0.094s; names 0.000s; raw GetXData 0.031s; decode 0.016s; marker-read total 0.141s; registration total 0.610s.

## Constraints

- GSD workflow started; use existing checkout only, use_worktrees=false, sequential file writers, no worktree/copy/clone.
- Do not commit or push; the user requested a fix, not a commit.
- Use GitNexus graph first for concepts, named symbols and callers. MUST run impact before each source-symbol edit, report callers/processes/risk and warn before HIGH/CRITICAL edits. UNKNOWN requires confirming text search. Also search all actual callers before shared-function edits.
- Small root-cause fix, no unrelated refactor. Preserve UTF-8 exactly one BOM and CRLF in changed LSP/DCL.
- NO mock/stub/fake-runtime tests/harness/fixtures. NO Core Console substitute. Only static checks or scripts controlling/reading actual AutoCAD desktop.
- Direct desktop verification on both specified DWGs and through H566 required before claiming done. Confirm active DWG, scope, idle state and Undo ownership before test. Do not save DWG or edit/delete source/old outputs. Read back actual entities, duplicates, colors/layers, source preservation, layer and Undo state.
- Main orchestrator handles live desktop connection and test coordination independently; code investigation belongs to session manager/debugger. Do not duplicate the orchestrator's host-access troubleshooting.
- All symptoms are already supplied. Do not ask to reconfirm the logs, approve investigation, choose fix-now versus plan, or otherwise re-ask the user's decision to fix. Ask only genuinely unresolved decisions.
- Keep status truthful and verification pending until real desktop H566 flow was run. If inaccessible say exactly: Chưa xác minh trực tiếp trên AutoCAD.

## Eliminated

- hypothesis: COM object acquisition or `h566-object` liveness checks dominate the slow stage
  evidence: On the slow DWG, `h566-object` plus Handle reads all 885 in 15ms; direct `vlax-ename->vla-object` plus Handle takes 16ms, while `cp-reg-com-data` alone takes 22,438ms.
  timestamp: 2026-11-10

## Evidence

- timestamp: 2026-11-10
  checked: User timing logs.
  found: Nearly entire 21.905s gap is raw GetXData; candidate-count difference is only 885 versus 774 and decode times are equal.
  implication: Investigate native marker/XData read path rather than station matching or geometry tolerance.
- timestamp: 2026-11-10
  checked: GSD runtime and checkout.
  found: GSD @opengsd/gsd-core 1.20.1 initialized; clean master checkout; workflow.use_worktrees=false, tdd_mode=false.
  implication: Continue in-place without commits or simulated tests.
- timestamp: 2026-11-10
  checked: Initial desktop MCP connectivity.
  found: Civil3D plugin localhost:8080 unreachable; generic AutoCAD process_command returned None without usable state.
  implication: Main orchestrator will check actual Windows AutoCAD COM/desktop access; these tool results do not establish that AutoCAD itself is unavailable.
- timestamp: 2026-11-10
  checked: Phase 0 knowledge recall and project skill discovery.
  found: MemPalace CLI is unavailable, .planning/debug/knowledge-base.md does not exist, and no project-local agent skills are present; GitNexus skill indexes were read.
  implication: No prior debug resolution to test; use the required keyword fallback (no candidates) and proceed to live GitNexus graph queries.
- timestamp: 2026-11-10
  checked: GitNexus repository binding and index freshness.
  found: Repository autolisp is the only matching project index, bound to D:/projects/autolisp; its index is current at ff059c6 with 225 symbols, 384 edges, and 20 processes.
  implication: Graph queries can be used for registration path and caller analysis; the CLI rejects multiword search text in this shell invocation, so narrow it to one token and verify source with graph plus text search.
- timestamp: 2026-11-10
  checked: GitNexus query for registration.
  found: Fresh autolisp graph returns registration modules registration-box.lsp, registration-record.lsp, registration-one.lsp and station-resolve.lsp; the only ranked process is an unrelated legacy-check script.
  implication: Query output identifies likely registration modules but not the native XData read call chain; refine by searching the exact XData term and use symbol context before source tracing.
- timestamp: 2026-11-10
  checked: Registration source search for XData and marker reads.
  found: `cp-reg-marks` in src/functions/registration-box.lsp performs marker scanning and logs raw GetXData timing; downstream `cp-reg-recs` is in station-resolve.lsp; `cp-reg-one` is in registration-one.lsp. Text search found direct call sites in actions/dongtk.lsp, actions/giuak98.lsp, and functions/k98-layers.lsp.
  implication: These are the key implementation/caller candidates; exact call graph still needs confirmation because guessed contexts were not found despite source definitions.
- timestamp: 2026-11-10
  checked: Full implementations in registration-box.lsp, registration-record.lsp, registration-one.lsp, and station-resolve.lsp.
  found: Each cp-reg-marks candidate calls cp-reg-com-ed; cp-reg-com-ed performs an unfiltered entget for DXF type/layer and then cp-reg-com-data performs a second entget filtered to H566REG. cp-reg-marks filters to TEXT/SOLID/LINE/CIRCLE on H566_* layers, validates V2 payload and geometry/layer/role, and cp-reg-recs consumes the in-memory index. The XDATA shape is app H566REG with V2, role, station handle, guide handle, original layer, station layer, text identity, top point, bottom point, and axis X.
  implication: There is a potential duplicate entity-read path, but the timing logs attribute delay to the raw XDATA read and this source's first unfiltered entget does not request XDATA; a code-only optimization is not yet proven to explain a 700x per-candidate gap. Need actual per-entity timing/metadata on slow and fast DWGs before selecting safe fix.

- timestamp: 2026-11-10
  checked: Static source-format and delimiter validation after the reader patch.
  found: An initial scan found two unmatched outer forms; the fallback block was moved outside the object-conversion `if`. Final static scan passes exactly one UTF-8 BOM, CRLF-only line endings, and balanced AutoLISP strings/parentheses; `git diff --check` is clean. No Core Console, mock, stub, or fake-runtime tests were run.
  implication: Source is ready for real AutoCAD reload, but static checks do not verify COM output parity or H566 behavior.
- timestamp: 2026-11-10
  checked: Coordinator's same-process AutoCAD2025 native reader and database comparison.
  found: Exact old `cp-reg-com-data` takes 22,438ms for all 885 slow-DWG H566REG entities; direct VLA GetXData takes 46ms. Fast DWG 777: native entget 32ms, VLA GetXData 47ms. Across 6,990 relevant-layer entities: GetXData 141ms vs entget 177,187ms. Slow DWG RegisteredApplications.Count is 422,271 vs 342 fast; model entities 248,394 vs 203,375; DWG sizes 22.27MB vs 19.75MB. Object conversion/liveness is only 15–16ms for 885.
  implication: Native filtered entget's cost is amplified by the slow drawing's enormous REGAPP table; targeting H566REG via VLA GetXData avoids that traversal. Never purge/clean the user's REGAPP table.
- timestamp: 2026-11-10
  checked: Coordinator's pre-patch live H566 DCL baseline in the fast DWG.
  found: Real operation on Km39+980.00/tag 10FD23 created exactly two yellow SOLID markers and one H566_VONGTRON CIRCLE (R70); 147 source entities and 777 pre-existing markers were unchanged; model delta was 3, CLAYER restored, UNDOCTL 53 with the owned group closed. The operation ran with the old reader and is a baseline, not verification of the patch.
  implication: Actual DCL and readback are functioning despite RDP disconnect; the coordinator can rerun the same station after patch reload and check replacement without duplicates.
- timestamp: 2026-11-10
  checked: `cp-reg-one` create/retire behavior and coordinator's selected real test stations.
  found: `cp-reg-one` creates replacement markers first, retires only the old same-key set after full success, and on failure deletes only newly made entities; batch updates the marker index. Slow target is KM123+019.53/tag A78F41 (no prior markers); fast target is Km39+980.00/tag 10FD23 (zero prior markers before the baseline run).
  implication: Safe repeat test: register, register again to confirm the same three-marker set replaces rather than duplicates, then undo only the H566-owned groups back to the pre-test state; never save either DWG.

- timestamp: 2026-11-10
  checked: Coordinator's full pre-patch desktop H566 baselines and cleanup on both exact DWGs.
  found: Slow KM123+019.53/tag A78F41 baseline took 23.171s total (22.484s labeled raw GetXData), created exactly 3 yellow markers, left 86 source entities and all 885 old markers unchanged, and one owned Undo restored model delta 0 with CLAYER 0/UNDOCTL 53. Fast Km39+980/tag 10FD23 baseline took 0.688s (47ms raw read), created exactly 3 markers, and one owned Undo restored the 777 old markers. Both drawings now have no test entities.
  implication: Original user-visible slowdown and safe H566 drawing/Undo lifecycle are reproduced on real AutoCAD before the patch; not post-patch verification.
- timestamp: 2026-11-10
  checked: Coordinator's patch handoff status.
  found: Main is reloading the current registration-record.lsp module, recording its hash, and running read-only parity against all saved pre-patch marker tuples. No code/runtime edits or H566 patch rerun results have arrived yet.
  implication: Source must remain unchanged while coordinator completes tuple parity and real H566 runs; keep session status verifying until that evidence returns.
- timestamp: 2026-11-10
  checked: Coordinator's native UAT of the patched `cp-reg-com-data` helper.
  found: A missing close parenthesis at line 115 nests `(setq fallback T)` in the true `progn` and makes the numeric-code increment at line 117 the `else` branch of `(if (numberp ...))`; numeric codes therefore never advance and the `while` loops indefinitely. AutoCAD is stuck during reload/parity. No source/output entities changed; coordinator will not kill AutoCAD or save either drawing and now owns source edits.
  implication: Keep session verifying. Do not edit source or terminate AutoCAD. Coordinator will repair nesting after impact, then rerun structural checks, reload, all-marker tuple parity, and real H566 checks; the prior static balance check did not catch this semantic branch error.

## Resolution

root_cause: `cp-reg-com-data` used `(entget en '("H566REG"))` for every candidate, and this native filtered read costs ~22.4–23.4s on the Trà Lĩnh DWG (885 markers) versus 46ms for VLA `GetXData`; the same native read is 31ms on Thất Khê (777 markers). The slow drawing has 422,271 registered applications versus 342, so its REGAPP table amplifies the native filtered-entget path; liveness/object acquisition is only 15–16ms for all 885. Root cause is the conjunction of the reader choice and drawing-specific REGAPP database cost.
fix: Change only production helper `cp-reg-com-data` to VLA `GetXData`, reuse `cp-reg-com-val` and bounded native `mapcar`/`vl-every`/`vl-some`, and preserve `(T app)`, `(T nil)`, and nil/error semantics. A single catch wraps COM conversion; COM errors, invalid payload shape, or suspect `?` strings use the previous native reader. The final reader has no explicit while loop. No marker selection, validation, provenance, creation, Undo, or public H566 routing changed.
verification:
  static_source: {result: pass, checks: exactly one UTF-8 BOM, CRLF-only, balanced strings/parentheses, no explicit reader loop, git diff --check}
  target_test: {result: pass, host: AutoCAD 2025 desktop 25.0s, slow_station: KM123+019.53, fast_station: Km39+980.00, flow: H566 DCL Đăng ký with actual scan corners, first_and_repeat: both drawings}
  native_parity: {result: pass, slow: 885 markers with 0 tuple differences and 22125ms native versus 156ms final reader, fast: 777 markers with 0 differences and 16ms native versus 125ms final reader, total_markers: 1662}
  slow_gui_timing: {before_total_s: 23.171, before_raw_s: 22.484, after_total_s: 0.704, after_raw_s: 0.156, repeated_total_s: 0.703, repeated_raw_s: 0.157}
  fast_gui_timing: {before_total_s: 0.688, after_total_s: 0.719, after_raw_s: 0.141, repeated_total_s: 0.703, repeated_raw_s: 0.141}
  drawing_safety: {result: pass, unchanged_slow_sources: 85, unchanged_fast_sources: 147, unchanged_existing_markers: 1662, output: two yellow SOLIDs on H566_lytrinh plus one yellow CIRCLE radius 70 on H566_vongtron, repeat_count: 3 not 6, final_test_markers: 0, CLAYER_restored: true, UNDOCTL_before_and_after: 53, open_owned_group: false, immediate_single_U: restores pretest counts on both drawings, view_restored: true}
  final_databases: {slow_model_entities: 248394, fast_model_entities: 203375, slow_REGAPPs: 422271, fast_REGAPPs: 342, purged: false, DWG_saved: false, host_idle: true}
  maintained_check: {result: pass_on_real_AutoCAD, file: .planning/debug/registration-xdata-readonly-check.lsp, markers: 777, differences: 0, native_ms: 31, new_ms: 141}
  graph: {impact: UNKNOWN with confirmed textual callers, detect_changes: 2 tracked files and 0 mapped symbols, limitation: index does not resolve these AutoLISP definitions; zero is not proof of no impact}
  excluded: No mocks, stubs, fake runtime, geometry simulation, fixture harness, Core Console, worktree, clone, commit, or push.
  remaining_limits: Older AutoCAD versions and the legacy COM question-mark fallback were not directly exercised; not claimed verified.
  guardrail_verdict: pass for the two requested DWGs on actual AutoCAD 2025 desktop
  incident: The first agent patch had a non-advancing while branch and froze the verification process; the user force-closed and reopened AutoCAD. That intermediate patch was discarded. The coordinator replaced the loop with bounded native list operations, first tested one real marker, reloaded the full entry successfully, then reran all final checks. All final source/marker comparisons and view restoration are against the reopened drawings. No claim is made about unsaved work lost during the user's forced restart.
  undo_test_note: Native readback Lisp expressions insert their own Undo entries. Interleaved Undo/readback was not accepted as proof; final dedicated H566 run followed immediately by one U restored model delta 0 and all original marker signatures on each drawing. Intermediate owned test markers were removed only by verified test handles; old outputs were not deleted.
  final_source_sha256: 0E4472D158C59ADE6BEF076AA63E5485BAB22B85F9667735F67D6D5DCB0E6A15
files_changed:
  - src/functions/registration-record.lsp
  - .planning/debug/registration-xdata-readonly-check.lsp
  - .planning/debug/registration-xdata-slow.md

## Re-run the real-host supplementary check

With a real DWG active and AutoCAD idle, APPLOAD `src/hoang_566.lsp`, then run:

```lisp
(load "D:/projects/autolisp/.planning/debug/registration-xdata-readonly-check.lsp")
```

This only reads actual H566REG entities and prints exact native-versus-COM parity/timings. It does not simulate AutoCAD and does not replace the H566 dialog registration/rerun/Undo tests above.

## Final evidence artifacts

Actual host artifacts are under `C:/Users/ngleh/AppData/Local/Temp/`:
- `h566-registration-parity-final-slow.txt`, `h566-registration-parity-final-fast.txt` — all-marker tuple parity after successful full entry reload.
- `h566-registration-after-slow-first.txt`, `h566-registration-after-slow-repeat.txt`, `h566-registration-after-fast-first.txt`, `h566-registration-after-fast-repeat.txt` — actual generated geometry, colors, layers, ownership and unchanged source checks.
- `h566-registration-after-slow-single-U-final.txt`, `h566-registration-after-fast-single-U-final.txt` — zero test outputs, zero original-source/marker changes, original model entity counts, CLAYER and closed Undo state.
- `h566-registration-restored-slow.txt`, `h566-registration-restored-fast.txt` — view and settings restoration.
- Native command logs: `08_DTL_VNR_B=22m_Km121+000-Km123+861_V4(Chinh DD CT)_1d2d4cd2e.log` and `TN_KM35-KM40_  file chay BVTC 22m_ file chay 06102026_1e7d9364a.log`.

