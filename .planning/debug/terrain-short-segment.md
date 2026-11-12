---
status: resolved
trigger: "nếu nét đủ nhỏ thì vẽ đường hiện trạng bị bỏ qua, dùng gsd fix cho tôi"
created: 2026-11-12
updated: 2026-11-12
---

## Current Focus

hypothesis: Confirmed for the reported section: source entity 8723C7 contains A→B=0.023512729 (<0.05), while `tb-low-one` assigns both endpoints using the 0.05 node tolerance and discards the resulting same-node edge; output A7CBB6 therefore follows the coincident Vet bun A→C diagonal.
bug_class: deterministic geometry/topology loss from tolerance-based noding
test: Completed parent-owned AutoCAD 2025 H566 `op_danhcap` / `Đường hiện trạng` run in the CT9 / Cọc 10 / KM121+054.52 region; post-run entity/source readback is recorded below.
expecting: The scoped run produced an open 54-vertex terrain polyline retaining the 0.023512729-unit A→B edge. This confirms the reported case only; unrelated-gap behavior, other operations, and repeat-run deduplication remain unverified.
reasoning_checkpoint:
  hypothesis: "The confirmed A→B source edge is lost because its 0.023512729 length is below `tb-low-one`'s 0.05 endpoint-node tolerance, so both ends map to one node and the edge is discarded."
  confirming_evidence:
    - "Native AutoCAD confirms source 8723C7 contains A→B=0.023512729 and existing output A7CBB6 contains A→C without B."
    - "Source inspection confirms `tb-low-one` maps both endpoints with `tol` and omits an edge when `ia` equals `ib`."
  falsification_test: "The native H566 rerun retained A→B, so this falsifier did not trigger for the reported case. Broader topology cases remain unverified."
  fix_rationale: "Pre-seed both endpoints of every short segment at 1e-8; during assignment use 1e-8 only when an endpoint exactly matches a pre-seeded node, otherwise retain `tol` for normal joins."
  blind_spots: "Only the reported terrain operation and section were natively verified. Other short-edge arrangements, unrelated gaps, the finishing-line route, and repeated-run deduplication were not tested."
  candidate_causes:
    - "code: `tb-low-one` merges all endpoints using the 0.05 path tolerance and drops same-node edges."
    - "data: source 8723C7 contains a valid 0.023512729-unit A→B edge, shorter than that tolerance."
    - "config: the existing `Đường hiện trạng` operation supplies tol=0.05; no separate environment cause is evidenced."
  and_gate: "yes — both the sub-0.05 source edge and the 0.05 noding rule are required for this reported collapse; neither condition alone produces the observed loss."
next_action: none — the reported issue is user-confirmed resolved; no further UI, geometry, or AutoCAD verification is authorized for this session.


## Symptoms

expected: The generated terrain line follows every valid connected source segment, including the short kink circled in screenshots/22.png.
actual: The user reports that sufficiently small line segments are skipped when drawing the existing terrain.
errors: No textual error supplied; the report is a geometry discrepancy shown in two images.
reproduction: H566 page `Vẽ hình`, native terrain button key `op_danhcap` / label `Đường hiện trạng`, on the confirmed AutoCAD 2025 DWG `D:/projects/kcs-tool/workspaces/4. tra_linh/TNTK-DDTL/08_DTL_VNR_B=22m_Km121+000-Km123+861_V4(Chinh DD CT).dwg`, section CT9 / Cọc 10 / KM121+054.52.
timeline: Not supplied.

## Constraints

- Work only in D:/projects/autolisp; no worktrees or substitute clones; workflow.use_worktrees=false.
- No commits, pushes, DWG saves, source entity edits/deletion, or removal of pre-existing results.
- Graph-first investigation; impact before editing each symbol; UNKNOWN requires text confirmation; surface HIGH/CRITICAL risk before editing.
- Keep changes minimal and LSP/DCL UTF-8 with one BOM and CRLF.
- No mock/stub/fake runtime, simulation harness, or geometry fixture. Static checks and real AutoCAD desktop only.
- Parent orchestrator owns desktop connection, DWG/scope confirmation and native H566 test. Agent must not manipulate the drawing independently.
- Do not mark fixed/complete until the actual H566 operation on the reported drawing has been verified. Otherwise state “Chưa xác minh trực tiếp trên AutoCAD”.

## Evidence

- Initial checkout: branch fix/quick-261111-vmd-k95-layer; only untracked screenshots/21.png and screenshots/22.png.
- .planning/config.json: workflow.use_worktrees=false, tdd_mode=false.
- AutoCAD MCP process_command read-only status request returned None; this provides no connection or drawing-state evidence.
- 2026-11-12: Screenshot 21 shows the CT9 / Cọc 10 cross-section around KM121+054.52 with several calculated K95 areas; screenshot 22 is a zoom of a selected very short vertex-to-vertex segment on a green profile. The screenshots show geometry but do not identify which H566 operation produced or consumed it.
- 2026-11-12: GitNexus binds to repo `autolisp` at D:/projects/autolisp, but its index is stale by one commit (indexed 15b88d2; HEAD 92312de). Its symbol/process graph has no AutoLISP function nodes for candidate modules; symbol context lookups for `tb-low-*`, `gui-op`, and `c:H566` return not found. Do not refresh the index in this read-only pass.
- 2026-11-12: MemPalace CLI is unavailable and `.planning/debug/knowledge-base.md` is absent, so Phase-0 semantic/keyword recall could not surface a prior resolution.
- 2026-11-12: H566 source maps the displayed `Đường hiện trạng` button (`src/hoang_566.dcl:293-295`) through `gui-op` (`src/screens/pld.lsp:38-87`) to `h566-op-danhcap` (`src/actions/danhcap.lsp:253-255`), then `tb-trace-run nil`, which sets output layer `H566_duonghientrang`/ACI 3 and calls `tb-low-paths` with `fuzz=0.05` (`src/actions/danhcap.lsp:12-16,143-175`). This is the dedicated open existing-terrain line generator.
- 2026-11-12: The low-line input reader retains every open straight polyline vertex and rejects only zero-ish edges (`1e-8`); `tb-low-one` likewise initially retains segments longer than `1e-8` (`src/functions/trim-weld.lsp:208-240`, `src/functions/lowline-run.lsp:56-119`). It then maps every segment endpoint through `tb-add-node(..., tol=0.05)`; `tb-node-at` merges any XY point within strict `< tol`, and `tb-low-one` drops an edge when both endpoints map to the same node (`src/functions/trim-repair.lsp:214-230`, `src/functions/lowline-run.lsp:111-119`). This was a source-level candidate before parent readback; the native before/after evidence below confirms it for the reported A→B edge.
- 2026-11-12: The low-line path is shared by `h566-op-danhcap` (existing terrain) and `h566-op-duonghoanthien` (finishing line), both via `tb-trace-run`; text search found `tb-low-one` called only by `tb-low-paths`, `tb-add-node` only by `tb-low-one`, and `tb-node-at` only by `tb-add-node`. `tb-hit-p` has additional callers in trimming/welding (`tb-cat`, `tb-twin-p`, `tb-weld-link`) and the low-line walker, so a global tolerance change there would widen the blast radius.
- 2026-11-12: The alternative DCL `bo k95` button (`src/hoang_566.dcl:305-307`) maps to `h566-op-bolopdap` → `cp-bo-run "DAP"` → `cp-dap-trace-jobs` (`src/actions/boundary.lsp:29-44,208-217,494-497`). That path creates closed `H566_K95` source rings from selected Bo K95 layers; the `Đường hiện trạng` layer is explicitly an admission/ground source, never a DAP graph edge (`src/functions/dap-trace.lsp:162-214,357-434`). K95 source edge capture/noding uses exact source vertices/contacts and only exact-equality suppression; its ring normalization removes collinear vertices, not segments by a short-length threshold (`src/functions/boundary-records.lsp:141-155`, `src/functions/dap-trace.lsp:7-24,63-107,685-709`). Static source therefore does not show the low-line 0.05 collapse in the K95 path.
- 2026-11-12: GitNexus `context` and `impact` return not-found for AutoLISP symbols (`tb-low-paths`, `tb-low-one`, `tb-add-node`, `h566-op-danhcap`, `cp-dap-trace-jobs`, `cp-dap-trace-node`); impacts report `risk: UNKNOWN`. Cypher confirms no `Function` or `Process` nodes for `src/` (file nodes only); returned processes point to Python checker scripts. Text search is the caller confirmation for this pass. Index is one commit behind; that intervening commit changes `src/actions/xoacongtrinhphu.lsp`, which is itself a text-confirmed `cp-dap-trace-node` caller, so the K95 graph impact is especially unresolved. No re-index was run because this pass is read-only.
- 2026-11-12: The screenshots alone showed a short green-profile kink but did not establish layer, handle, or operation. Subsequent parent-owned native AutoCAD evidence recorded below identified the actual terrain button, source polyline, output, and missing vertex; the screenshots were not used as proof of the result.
- 2026-11-12: Existing `tb-low-demo` source includes 0.05 and 0.0501 boundary examples, but no visible direct test case with an edge strictly below 0.05; it was inspected only, not run. No test, simulation, AutoCAD operation, or drawing mutation occurred.
- timestamp: 2026-11-12 — Parent's native AutoCAD 2025 inspection confirms the active drawing is `D:/projects/kcs-tool/workspaces/4. tra_linh/TNTK-DDTL/08_DTL_VNR_B=22m_Km121+000-Km123+861_V4(Chinh DD CT).dwg`; text handles 681A58 (`TuyOn: CT9`) and 681A56 (`KM121+054.52`) identify the reported section. H566 DCL page `Vẽ hình` / `pld` shows the native `Đường hiện trạng` button key `op_danhcap`, field layers `plinetntn,Vet bun,Danh cap`, natural layer `plinetntn`.
- timestamp: 2026-11-12 — Native source entity 8723C7 is an open AcDbPolyline on `Danh cap` with A=(423478.30733982357,2524977.1345648724), B=(423478.30733982357,2524977.1110521434), C=(423478.38947932376,2524977.1110521434); AB=0.023512729 and BC=0.0821395002 (total 0.10565222916193306). Existing output  A7CBB6 on `H566_duonghientrang` contains A then C, omitting B. `Vet bun` source 8723C9 also contains A→C and 8723C8 continues from C. Parent's native source snapshot records five relevant polylines, model count 248061. This directly satisfies the route + sub-0.05 edge + missing-output-vertex AND gate and confirms the low-line noding mechanism for this case.
- timestamp: 2026-11-12 — Fresh GitNexus `impact --direction upstream` for proposed `tb-low-one`, `tb-node-at`, `tb-add-node`, and `tb-low-paths` targets all returns not-found / `risk: UNKNOWN`; index is stale by one commit (15b88d2 vs HEAD 92312de) and contains no AutoLISP function/process nodes. Text caller confirmation: `tb-low-one` is called only by `tb-low-paths`; `tb-add-node` only by `tb-low-one`; `tb-node-at` only by `tb-add-node`; `tb-low-paths` feeds `tb-trace-run` for both `h566-op-danhcap` and `h566-op-duonghoanthien`, plus its self-check demos. `tb-hit-p` also serves trimming/welding callers (`tb-cat`, `tb-twin-p`, `tb-weld-link`), so do not broaden this patch to its shared matching behavior.
- timestamp: 2026-11-12 — Source inspection found `tb-trace-run` creates new output through `tb-path-poly`/`entmake` inside its own UNDO group and has no output delete/replacement/dedup path; repeated-run idempotency remains unverified. In the native run, new output A7CBBB was read back, but old handle A7CBB6 no longer resolves after user intervention. Do not claim the prior output was preserved or deleted. Parent did not save the DWG, alter/delete source entities, or perform geometry cleanup; H566 session is closed.
- timestamp: 2026-11-12 — Applied the parent-selected local correction in `tb-low-one`: pre-seed both endpoints of every segment shorter than `tol` at `1e-8`, then use `tb-node-at` at `1e-8` to select `1e-8` for pre-seeded endpoints or the original `tol` for other endpoints. No shared tolerance, helper, caller, demo, DCL, or other application source was changed.
- timestamp: 2026-11-12 — Static checks on `src/functions/lowline-run.lsp` passed: UTF-8 decode, exactly one BOM, CRLF-only line endings, balanced parentheses/closed strings, and `git diff --check`. Focused source diff contained only the `tb-low-one` correction. Parent selectively reloaded that function by SHA256 `db0bdc4acfa8ccc9c71f092ea880a64ac430eafc171a17c8cbfacbb9dcb38cca`; no startup demo/fixture was run.
- timestamp: 2026-11-12 — Parent's post-fix native readback on the active expected DWG at CT9 / Cọc 10 / KM121+054.52 used actual H566 button 128 (`Đường hiện trạng`) and produced new entity A7CBBB: open AcDbPolyline on `H566_duonghientrang`, ACI ByLayer 256 with layer ACI 3, 54 vertices, length 109.94218542477047. Consecutive A→B→C, including the 0.023512729-unit edge, is present. All five source polylines (8723C9, 8723C8, 8723C7, 8723C6, 671EF8) retained layer/color/open flags; coordinate deltas from the JSON baseline were at most 4.66e-10 from float round-trip, and short source 8723C7 had delta 0. Model count remained 248061. CLAYER=0 was restored, CMDACTIVE=0, UNDOCTL=53 with no active group bit. Parent did not save the DWG, edit/delete source, or perform cleanup. User confirmed “fix đưọc rồi”. The old output A7CBB6 no longer resolves after user intervention, so preservation/deletion and full idempotency are not claimed. Broader finishing-line cases, disjoint gaps, and repeated-run deduplication remain unverified; rerun behavior is additive by design.
- timestamp: 2026-11-12 — Parent refreshed GitNexus with `analyze --index-only` (229 nodes, 405 edges, 20 flows at HEAD 92312de); impact for `tb-low-one` still returns not-found / `risk: UNKNOWN`. Native callers were text-confirmed earlier. Keep UNKNOWN as unresolved, not low risk.

## Eliminated

- K95/DAP is eliminated for the reported output: the confirmed old result is open terrain output `H566_duonghientrang` created by `op_danhcap`, not a closed `H566_K95` ring.

## Resolution

root_cause: Confirmed tolerance-based node collapse: the valid 0.023512729-unit A→B source edge was merged under tb-low-one's 0.05 endpoint tolerance and discarded, so the pre-fix terrain output followed the coincident Vet bun A→C diagonal.
fix: Inside tb-low-one, pre-seed both endpoints of each segment shorter than tol via tb-add-node at 1e-8; for normal endpoint assignment, use 1e-8 only when tb-node-at finds a pre-seeded exact node, otherwise keep the original tol.
verification: Targeted native AutoCAD 2025 H566 `Đường hiện trạng` run confirmed new result A7CBBB retains A→B→C, including the 0.023512729-unit edge; source polylines and runtime state were read back unchanged within 4.66e-10 coordinate round-trip (the short source exactly unchanged), CLAYER restored, CMDACTIVE=0, and no active UNDO group. User confirmed “fix đưọc rồi”. Old output A7CBB6 no longer resolves after user intervention, so preservation/deletion and full idempotency are not claimed. Broader finishing-line cases, disjoint gaps, and repeated-run deduplication remain unverified; “PASS” applies only to the reported terrain case.
prevention: Why not caught: no native H566 check covered a valid source segment shorter than the 0.05 node tolerance; guard: this confirmed DWG case and output-vertex readback for short connected edges.
files_changed: src/functions/lowline-run.lsp; .planning/debug/terrain-short-segment.md
