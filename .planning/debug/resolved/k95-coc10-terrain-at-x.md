---
status: resolved
trigger: "Bo K95 tại Cọc 10 dừng: Nhiều nguồn đường hiện trạng tại cùng X. Người dùng yêu cầu dùng GSD fix."
created: 2026-11-12
updated: 2026-11-13
---

## Current Focus

hypothesis: Confirmed: source-count ambiguity was the false refusal; maximum valid terrain Y preserves the existing strict all-sources-below-Taluy admission without altering construction geometry.
test: Reloaded the changed module and ran public H566 > real DCL Bo K95 twice on AutoCAD 2025, Cọc 10 CT9 KM121+054.52, using the same region as the failing baseline; read back actual entities and compared all original DXF/XDATA.
expecting: Verified: two closed green H566_K95 polylines, total area 74.90440840274542 m2 (74.90 m2 displayed), forty source-supported edges, identical output handles/geometry on rerun, unchanged original 142 entities, restored variables and no open Undo group.
next_action: None for the reported Cọc 10 case. Changes are uncommitted; no DWG was saved. Manual U execution and other stations were not exercised.


bug_class: bohrbug

reasoning_checkpoint:
  hypothesis: DAP reports a false ambiguity because `cp-dap-trace-ground-elevation` increments once per valid ENAME profile and errors at count > 1, while the Cọc 10 input intentionally contains two different-height ground components at each Taluy top X; returning the highest valid Y allows the existing strict `top > ground` admission to prove the Taluy is above every source.
  confirming_evidence:
    - `src/functions/dap-trace.lsp:265-276` counts successful profiles and emits the observed error solely at `count > 1`; its caller compares Taluy `top` using strict greater-than.
    - Native public H566/DCL baseline reproduces on the exact region before geometry, with the same errors for handles 260EB5/260EB6.
    - Native snapshot shows plinetntn 671EF8 is 0.3 m above the lower Vet bun path at the checked Xs; both Taluy top Ys exceed the upper candidate ground Y. Existing `H566_duonghientrang` remains the connected lower source edge.
    - Source-level enumeration found the elevation helper's only callers inside `cp-dap-trace-ground-admit`; GitNexus context/impact returned UNKNOWN for these LSP symbols, and text search was used to confirm callers.
  falsification_test: On the identical H566/DCL region rerun, if a valid source profile with Y >= Taluy top is admitted, or if the same multi-source diagnostic remains despite valid per-source elevations, the fix or root-cause model is wrong.
  fix_rationale: Reducing successful Y values by maximum is conservative: `top > max(Ys)` implies `top > Yi` for every valid selected source. It neither chooses the lower path nor inserts/joins geometry; per-entity ambiguity, invalid/error profiles, missing coverage, ownership/space/plane checks, source graph, and the K98 shared helper remain unchanged.
  blind_spots: Native verification covers the reported Cọc 10 case on AutoCAD 2025 only. Other stations/AutoCAD versions and executing a manual U command were not tested. The graph still cannot resolve AutoLISP function symbols; caller coverage is source-confirmed, not graph-proven.
  candidate_causes:
    - code: The DAP admission helper treats source count > 1 as ambiguity instead of requiring top to exceed all valid source heights.
    - data: The selected raw ground layers intentionally overlap at X while representing distinct natural and lower Vet bun/Danh cap components.
    - config: `Đường hiện trạng` selects the component layers together, as designed for this drawing.
  and_gate: yes — the false refusal requires both the any-multiple-source code rule and overlapping configured ground components at the same checked X; either condition alone does not produce this failure.

## Symptoms

expected: H566 Bo K95 creates the correct connected K95 boundary at Cọc 10 without changing source entities.
actual: Both Taluy source records are rejected and the operation stops before modifying geometry.
errors: "Bỏ qua DAP 423476.643,2524980.909 Taluy 260EB5 [Taluy Trai] tâm=(423464.348,2524979.969): Nhiều nguồn đường hiện trạng tại cùng X. Bỏ qua DAP 423476.643,2524980.909 Taluy 260EB6 [Taluy Phai] tâm=(423491.823,2524978.752): Nhiều nguồn đường hiện trạng tại cùng X. Không đọc được trạm/quyền sở hữu nguồn K95: Nhiều nguồn đường hiện trạng tại cùng X.. CPDG dừng, chưa sửa hình học."
reproduction: In the user's real drawing, run H566 > Bo K95 and scan Cọc 10 around (423476.643,2524980.909).
started: Unknown; do not infer a regression commit from recent history alone.

## Constraints

- Existing checkout only; workflow.use_worktrees=false. File writes sequential. No commits or pushes requested.
- GitNexus graph-first investigation, impact before every symbol edit; UNKNOWN must be investigated, HIGH/CRITICAL warned before edits.
- Minimum root-cause diff. Preserve UTF-8 with one BOM and CRLF for edited LSP/DCL.
- No mock/stub/fake runtime, no simulated geometry harness, no Core Console substitute. Quick static checks and actual AutoCAD desktop only.
- Before any drawing change: confirm the correct DWG, Cọc 10 scope, idle command state and Undo ownership. Do not change/delete source or pre-existing unrelated results. Do not save DWG.
- Completion requires reloaded source and the actual H566 flow at Cọc 10, with entity geometry/readback, layers/colors/area/counts, rerun ownership/deduplication, source preservation, CLAYER restoration and owned Undo closure checked.
- If blocked, explicitly report: Chưa xác minh trực tiếp trên AutoCAD.

## Evidence

- timestamp: 2026-11-13
  checked: Real AutoCAD 2025 post-patch H566/DCL end-to-end runs and native geometry readback
  found: Reloaded `D:/projects/autolisp/src/functions/dap-trace.lsp` on the verified idle desktop, then used public H566, the real DCL Bo K95 button, and WCS scope (423420,2524955)-(423530,2525007). The first run created closed polylines A7CBC0 and A7CBC1 on H566_K95, explicit ACI 3, areas 23.856268047655441 and 51.048140355089977 m2; sum 74.90440840274542 m2 matches the drawing's 74.90 m2 label. The repeated identical H566/DCL run kept exactly those two handles, vertices, areas, layers and colors, with 144 entities in scope (142 original + 2 K95). The existing rerun reporting prints a generic no-new-boundary warning despite correctly leaving existing outputs unchanged; this unrelated message was not changed.
  implication: The actual reported case is fixed and rerun does not duplicate results. This is desktop execution, not an internal-only calculation, mock, or Core Console substitute.

- timestamp: 2026-11-13
  checked: Native source preservation, edge support and operation-state readback
  found: Full entget with all XDATA for all original 142 scope entities was byte-for-byte identical before and after both patched runs, including existing CPDG_TC A7CBAC/A7CBAD, source terrain A7CBBB and guide A7CBB4. Native vlax-curve closest-point queries at each output edge's endpoints and midpoint found source support for all 19 + 21 edges; no unsupported edge, maximum observed readback distance 4.65661e-10 m (1e-8 readback-only bound, not a changed geometry tolerance). After each operation CMDACTIVE=0, CLAYER=0, UNDOCTL=53 (bit 8 clear), OSMODE=16383, CMDECHO=1 and host idle. No save or source editing was issued. The initial desktop-driver foreground guard stopped once without sending the second point; the same owned capture was completed safely and the guard was corrected before both successful patched runs.
  implication: Geometry follows actual source curves without new gap-bridging; sources, old results, current layer and owned Undo closure are preserved. Actual manual U execution was not tested.

- timestamp: 2026-11-13
  checked: Supplemental native queries on actual current-ground ENAMEs, not synthetic test geometry
  found: kb-ground-read accepted actual 671EF8, 8723C9, 8723C8 and 8723C6. At both actual Taluy top X positions, forward and reversed real-profile lists returned the same successful elevation. At the actual vertical Vet bun endpoint X=423463.0517470265, both orders still returned tn-canh-dung-hoac-suy-bien; at X=423600 with no actual coverage, both orders refused missing coverage.
  implication: Multiple valid source components no longer create false ambiguity, while real per-profile geometry errors and absent coverage still fail closed.

- timestamp: 2026-11-13
  checked: Final static and graph checks
  found: git diff --check, exactly one UTF-8 BOM, CRLF-only line endings and balanced strings/parentheses passed. The source diff remains one function in one file (4 insertions, 2 deletions). GitNexus context/impact cannot resolve cp-dap-trace-ground-elevation (UNKNOWN); source search confirms all three call sites belong to cp-dap-trace-ground-admit, reached through pick -> bucket-job -> jobs -> cp-bo-run DAP. detect_changes(scope=all) sees one changed file but zero indexed symbols, so its low/zero-symbol summary is not evidence of zero impact. No commits or pushes were made.
  implication: The edit is scoped to DAP/Bo K95 terrain admission; shared K98 readers and construction geometry are untouched, with graph coverage limitations explicitly retained.

- timestamp: 2026-11-13
  checked: Static-only verification of the patch
  found: `git diff --check` passed; `src/functions/dap-trace.lsp` still has exactly one leading UTF-8 BOM, CRLF-only line endings, balanced parentheses/strings, and a six-line one-file diff limited to `cp-dap-trace-ground-elevation`.
  implication: Source formatting and minimality checks pass. No AutoCAD, geometry mock, or fake-runtime tests were run; native H566 verification remains pending with the parent.

- timestamp: 2026-11-13
  checked: Minimal source patch in `src/functions/dap-trace.lsp`
  found: Only `cp-dap-trace-ground-elevation` changed. It still propagates any profile error except no-coverage and refuses when no profile succeeds; successful profile elevations now reduce to maximum Y instead of returning an ambiguity error for count > 1.
  implication: The existing strict Taluy admission compares against the highest actual source height, which implies clearance above every successfully read source. No source-edge construction, `kb-ground-y`, or K98 path changed; native verification remains mandatory.

- timestamp: 2026-11-13
  checked: Exact original issue reproduction via public H566 on AutoCAD desktop
  found: Parent ran H566 > native DCL Bo K95 button 131 > region `_non *423420,2524955,0` to `_non *423530,2525007,0`. The captured native command log reproduces the same `260EB5` and `260EB6` “Nhiều nguồn đường hiện trạng tại cùng X” refusals, then K95 ownership failure before geometry. Only the owned returned DCL was closed; no source/drawing change or DWG save occurred. Full command tail is in `C:/Users/ngleh/AppData/Local/Temp/h566-k95-coc10-baseline-result.txt`.
  implication: Original bug is reproducible through the exact public H566/DCL flow on the correct drawing; later parent verification can use the identical sequence and compare real drawing state.

- timestamp: 2026-11-13
  checked: Native geometry at each Taluy top check X from the JSON snapshot
  found: Left Taluy 260EB5 top is `(423465.64341984328, 2524980.6169813033)`; at that X both plinetntn 671EF8 and Vet bun 8723C9 have linearly interpolable support. Right Taluy 260EB6 top is `(423487.85092570219, 2524980.7380965492)`; plinetntn 671EF8 and Vet bun 8723C8 both span that X. Source vertices show the natural line is exactly 0.3 m above the corresponding Vet bun line on each span.
  implication: Both Taluy maxima are well above all candidate ground records at their tested X, so selecting the maximum of valid profile heights is conservative for this failure and does not require creating/connecting any terrain edge.

- timestamp: 2026-11-13
  checked: Precise native JSON source/target vertex ranges at the reported Cọc 10 DAP location
  found: Taluy left source 260EB5 ends at its top `(423465.64341984328, 2524980.6169813033)`; Taluy right source 260EB6 starts at its top `(423487.85092570219, 2524980.7380965492)`. At the station axis, `plinetntn` 671EF8 is `(423476.64341984328, 2524977.2563102776)`, while Vet bun 8723C9 spans X=423476.63341984292–423476.65341984347 at Y=2524976.9563102778. The natural line is 0.3 m above the lower Vet bun path; the connected H566_duonghientrang uses the lower value.
  implication: This is intentionally layered multi-surface data, not same-height duplicate fragments. Need calculate exact upper/lower surface values at the Taluy top X endpoints and verify the proposed maximum remains below each top before patching.

- timestamp: 2026-11-13
  checked: Native pre-run snapshots and saved H566 session file supplied by parent
  found: `h566-k95-coc10-session.txt` confirms live `*H566-LOAD-OK*=T`, selected `Đường hiện trạng`=`plinetntn,Vet bun,Danh cap`, `Bo K95` includes both Taluy layers and existing `H566_dongtk,H566_duonghientrang`, and `*CPDG-RAD*=70.0`. The entity snapshot shows `H566_duonghientrang` A7CBBB is an open lower path with a vertex at X≈423476.643, Y=2524976.95631. Pre-existing CPDG_TC outputs A7CBAD and A7CBAC exist and are explicitly out of scope for deletion/overwrite.
  implication: Runtime setup is not an obvious missing-layer/config issue; the intended ground layers and a prior lower path are present. The source patch must leave A7CBBB and both CPDG_TC entities untouched.

- timestamp: 2026-11-13
  checked: Parent-owned native AutoCAD inspection before H566 geometry run
  found: AutoCAD 2025 is connected and idle (`CMDACTIVE=0`, no active command, `UNDOCTL=53` with no active group, `CLAYER=0`); correct DWG and Cọc 10 scope confirmed. Public H566/DCL was opened and the Bo K95 button identified, but no geometry operation has run and no drawing edits/save occurred. Existing 566_CPDG_TC outputs must be preserved.
  implication: Native preconditions are satisfied; no drawing has been mutated. Parent can run the actual flow after a source patch and owns all AutoCAD operations.

- timestamp: 2026-11-13
  checked: Parent-provided read-only Cọc 10 source snapshot summary
  found: Configured `Đường hiện trạng` layers are `plinetntn`, `Vet bun`, and `Danh cap`. At axis X=423476.6434198433, source plinetntn handle 671EF8 has Y=2524977.2563102776, 0.3 m above Vet bun handle 8723C9 at Y=2524976.9563102778; additional Vet bun/Danh cap entities form intentionally overlapping current-ground components. Existing H566_duonghientrang A7CBBB is a connected lower path combining those layers. Taluy sources 260EB5/260EB6 and marker/guide are confirmed; the Cọc 10 K95 top at the axis is Y=2524980.909438609.
  implication: The same-height-fragment hypothesis is eliminated: the native data has valid overlapping component sources at distinct heights. Current code rejects these by source count before checking whether the Taluy top is above all valid ground candidates.

- timestamp: 2026-11-13
  checked: Complete ground-record/profile flow in `k98-side.lsp` and `dap-trace.lsp`, plus `cp-k98-buckets` in `k98-layers.lsp`
  found: `kb-ground-records` tracks seen ENAMEs; `cp-dap-trace-ground-records` deduplicates ENAMEs across selected layers; `cp-dap-trace-ground-profiles` calls `cp-k98-buckets` with a singleton record, drops records not uniquely assigned to the requested centre, confirms marker drawing space, and includes only matching station-plane geometry. Ownership ambiguity sets the K98 error state before terrain elevation counting.
  implication: Duplicate enumeration of one ENAME or unrelated station/space assignment does not explain the specific multi-source diagnostic; the remaining distinction is whether distinct ENAMEs yield distinct heights or a shared connected height at the checked X.

- timestamp: 2026-11-13
  checked: Full `src/functions/k98-layers.lsp` implementation of `cp-k98-buckets`
  found: Bucketing deduplicates an ENAME before assigning it to the nearest station circle its box touches; tied ownership sets `*CP-K98-WHY*` rather than assigning by iteration order. DAP tests each terrain record with a singleton bucket and retains only the requested `cen`, then requires the record to share marker space and station plane.
  implication: A single terrain ENAME is not counted twice by bucketing, and unrelated station/space/plane sources should not enter the profile list. Mis-bucketing is not currently supported as the cause; multiple same-station source ENAMEs remain the key data/code-policy distinction.

- timestamp: 2026-11-13
  checked: GitNexus upstream impact for `cp-k98-buckets`
  found: Target is absent from the graph; impact returns `risk: UNKNOWN`.
  implication: Graph cannot establish whether source ownership assignment contributes. Enumerate `cp-k98-buckets` source callers and inspect its implementation before eliminating this branch.

- timestamp: 2026-11-13
  checked: Complete read of `src/functions/dap-trace.lsp` and `src/functions/k98-side.lsp`
  found: `kb-ground-y` resolves one elevation within a single entity's segments and deduplicates equal Y values at shared vertices, but errors on multiple distinct heights. DAP builds a separate profile for each ENAME and `cp-dap-trace-ground-elevation` increments its count once per successful profile, rejecting when more than one entity covers X regardless of whether their Y values agree. The K98 caller independently counts unique source entities and also rejects count > 1. The DAP code comment says coincident entities remain competing sources.
  implication: The helper's cross-entity uniqueness policy is intentional/shared in K98, so changing `kb-ground-y` or broadly removing the multi-source refusal would risk relaxing ambiguity checks. The specific behavior to validate is whether Cọc 10 has a legitimate connected terrain path split across entities at identical Y, versus genuinely competing sources.

- timestamp: 2026-11-13
  checked: Source-level caller and definition search for `kb-ground-y` and the diagnostic validator
  found: `kb-ground-y` is defined in `src/functions/k98-side.lsp:325` and called by the DAP validator in `src/functions/dap-trace.lsp:267`, K98 readback validation at `k98-side.lsp:390`, and its self-checks at lines 421-434. `cp-dap-trace-ground-elevation` is called by `cp-dap-trace-ground-admit`; that admission helper is called by `cp-dap-trace-pick`, then `cp-dap-trace-bucket-job` / `cp-dap-trace-jobs`.
  implication: The target helper is shared with K98 behavior; any proposed change must be scoped to preserve K98 caller semantics, and the DAP validation chain is localized. Text search supplies caller evidence because GitNexus cannot resolve LSP symbols.

- timestamp: 2026-11-13
  checked: GitNexus context and upstream impact for `cp-dap-trace-ground-elevation` and `cp-dap-trace-ground-admit`
  found: Both symbols are not present in the GitNexus graph; `impact` returns `risk: UNKNOWN` for each.
  implication: Graph-based caller/process coverage is unavailable for these AutoLISP functions. Source reference enumeration is required and authoritative for call sites; do not treat empty impact results as low risk.

- timestamp: 2026-11-13
  checked: GitNexus context and upstream impact for `kb-ground-y`
  found: `context` reports symbol not found; `impact` reports target not found and `risk: UNKNOWN`.
  implication: The GitNexus graph cannot resolve this AutoLISP symbol, so caller safety cannot be inferred from the empty graph; confirm all references with source text search before editing.

- timestamp: 2026-11-13
  checked: Exact diagnostic literal search in `src/**/*.lsp` (used because graph query returned file-only/empty function results)
  found: `src/functions/dap-trace.lsp` lines 267-275 increment `count` once for each terrain profile row whose `kb-ground-y` result is `ok`, then reject whenever `count > 1` with the reported diagnostic.
  implication: Rejection is directly count-based at profile-row granularity; this supports testing whether multiple profile rows correspond to distinct terrain paths or multiple pieces of one connected path, but does not yet establish the real drawing's topology.

- timestamp: 2026-11-13
  checked: GitNexus context/query for K95/DAP candidates
  found: `context` did not find `cp-dap-trace-jobs` or `cp-k98-jobs`; query `at-x` returned DAP-related files but no LSP symbols/processes.
  implication: Graph provides no resolvable AutoLISP function nodes for these suspects. Per project rule, text search is now justified for these unresolved/literal references; confirm the gap via graph/schema and record impact limitation rather than treating absent callers as safe.

- timestamp: 2026-11-13
  checked: GitNexus concept query `DAP`
  found: The refreshed graph surfaced execution flows and indexed definitions for DAP/CPDG-related code, including `src/functions/dap-trace.lsp`, `dap-topology.lsp`, `dap-jobs.lsp`, `dap-audit.lsp`, `src/actions/boundary.lsp`, and `src/functions/k98-layers.lsp` / `k98-side.lsp`; it also surfaced K95-related checker paths in the index.
  implication: Candidate subsystem is the DAP/Bo K95 terrain pipeline. Use graph-level symbol enumeration/context and impact to localize the validation before reading source.

- timestamp: 2026-11-13
  checked: GitNexus query `K95`
  found: No processes, symbols, or definitions were returned.
  implication: K95 is not a directly indexed token/symbol; try the operation name or DAP domain terms rather than assuming absence of K95 path.

- timestamp: 2026-11-12
  checked: Phase 0 semantic recall and durable knowledge-base fallback
  found: MemPalace CLI is unavailable; `.planning/debug/knowledge-base.md` does not exist, so no matching prior resolution can be surfaced.
  implication: No known-pattern hypothesis is available; continue with the reported source geometry and code path.

- timestamp: 2026-11-12
  checked: GitNexus freshness and index refresh
  found: The graph was stale (indexed at 92312de while HEAD was 60585e5); `analyze --index-only` refreshed it to 229 nodes, 405 edges, 9 clusters, and 20 flows. Analyzer warned that 14 deduplicated flows were omitted at `maxProcesses`, 12 candidates were not traced, and 9 callees were skipped at `maxBranching`.
  implication: Query current graph, but absence of a flow or caller is not conclusive because graph coverage is explicitly truncated.

- timestamp: 2026-11-12
  checked: GitNexus query CLI syntax
  found: Help confirms positional `search_query` or `--query <text>`.
  implication: Search with a short single-token query to work around the shell/argument splitting observed when passing a multiword query.

- timestamp: 2026-11-12
  checked: GitNexus multiword query invocation
  found: The CLI still parsed the phrase as separate positional arguments despite quoting.
  implication: Use a one-token concept query, then follow candidate symbol names with `context`.

- timestamp: 2026-11-12
  checked: GitNexus query `terrain`
  found: No execution flows were returned; definitions point to `src/functions/dap-trace.lsp` and `src/actions/xoacongtrinhphu.lsp`.
  implication: The terrain concept narrows to DAP code, but no function-level graph suspect is yet identified; inspect targeted symbols and continue with query/context.

## Eliminated

## Resolution

root_cause: `cp-dap-trace-ground-elevation` rejects whenever more than one distinct current-ground entity has a valid elevation at X, even though DAP admission requires only that the Taluy top be strictly above every valid source height. At Cọc 10, configured natural terrain (`plinetntn`) and lower `Vet bun`/`Danh cap` components intentionally overlap at distinct elevations; both Taluy maxima are above the highest source, but the count-based refusal stops before that safe comparison.
fix: In `cp-dap-trace-ground-elevation`, keep individual profile validation and no-coverage/error refusals but return the maximum Y among successful ground profiles instead of refusing any count greater than one. The caller's strict `top > y` check thus requires the Taluy top to exceed every valid source; geometry source edges and shared K98 helper behavior are unchanged.
verification:
  - REAL DESKTOP VERIFIED on AutoCAD 2025, DWG `D:/projects/kcs-tool/workspaces/4. tra_linh/TNTK-DDTL/08_DTL_VNR_B=22m_Km121+000-Km123+861_V4(Chinh DD CT).dwg`, Cọc 10 CT9 KM121+054.52. Original refusal reproduced before patch via public H566/DCL; exact changed module reloaded before both successful post-patch public H566/DCL runs.
  - Created A7CBC0/A7CBC1: two closed H566_K95 polylines, ACI 3, total native Area 74.90440840274542 m2. Native readback found source support for all 40 edges. Identical rerun retained exactly the same handles/vertices/areas/colors; no duplicate.
  - Exact original 142-entity DXF/XDATA snapshots unchanged after first and repeated runs, including pre-existing CPDG results. CLAYER 0, OSMODE 16383, CMDECHO 1 restored; CMDACTIVE 0, UNDOCTL 53 (no open group), host idle. No save/commit/push.
  - Native actual-profile queries preserved vertical-profile and missing-coverage refusals; exact forward/reversed profile return equality was T at both real Taluy top X positions. Maximum ground Y readbacks: 2524978.935752308 (left), 2524976.839449792 (right).
  - First run log: `C:/Users/ngleh/AppData/Local/Temp/H566_NATIVE_K95_patched-first_66712326ba7b48af89cdfa0be1dc0421.txt`; rerun log: `C:/Users/ngleh/AppData/Local/Temp/H566_NATIVE_K95_patched-rerun_18229113bc02439daf562c0f48406932.txt`. Screenshots use the same basenames with .png.
  - Source snapshots: `C:/Users/ngleh/AppData/Local/Temp/h566-k95-coc10-entget-before.txt`, `h566-k95-coc10-entget-after-first.txt`, `h566-k95-coc10-entget-after-rerun.txt` in the same directory. Output snapshots: `h566-k95-coc10-output-first.json`, `h566-k95-coc10-output-rerun.json`. Native source-edge and admission/order readbacks share the `h566-k95-coc10-native-` prefix there.
  - Static diff/BOM/CRLF/parenthesis checks passed. GitNexus function-level impact remains UNKNOWN because LSP symbols are unindexed; all callers are source-confirmed. No mock/stub/fake runtime or simulated-geometry tests were used.
  - Not exercised: manual U execution, other stations, other AutoCAD versions. Existing generic no-new-boundary warning on the no-op duplicate rerun is unchanged and outside this fix.
files_changed:
  - src/functions/dap-trace.lsp: `cp-dap-trace-ground-elevation` now returns the highest valid ground Y at X.
