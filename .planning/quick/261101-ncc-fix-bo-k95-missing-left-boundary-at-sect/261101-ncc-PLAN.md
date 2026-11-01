---
phase: quick-261101-ncc
plan: "01"
type: execute
wave: 1
depends_on: []
files_modified:
  - src/functions/dap-trace.lsp
  - scripts/check_k95_anchor.ps1
  - scripts/check_drawing_inputs.py
  - README.md
  - docs/autolisp.md
autonomous: true
requirements: [SAFE-01, SAFE-02, SAFE-03, TEST-01]
estimate:
  tokens: 24000
  raw_tokens: 24000
  tasks: 2
  confidence: low
must_haves:
  truths:
    - "Bo K95 can find a valid left-hand ring when the first-layer component's smallest anchor lies on an approach/tail rather than on that ring; the existing right-hand ring remains unchanged."
    - "Candidates remain real atoms of the ordered first source layer. Each attempt uses the unchanged full source graph and unchanged greedy walker; no tolerance, intermediate bridge, branch choice or source coordinate is altered."
    - "An already-valid canonical walk remains unchanged. After that anchor fails, retry only source-closed clockwise walks; never rescue a tail with a newly generated chord. Canonical direction is first and at most one ring is accepted per first-layer component. Job provenance, duplicate suppression, readback and owned Undo remain intact."
    - "A runnable check executes the production AutoLISP selection logic in AutoCAD. Source-contract results, native computation and H5 drawing/Undo acceptance are reported separately."
  artifacts:
    - path: src/functions/dap-trace.lsp
      provides: "Deterministic fallback to another real anchor after both directions of the preceding anchor fail, connected to cp-dap-trace-bucket-job"
    - path: scripts/check_k95_anchor.ps1
      provides: "One dependency-free native AutoLISP regression command with genuine RED/GREEN evidence and drawing-state guards"
    - path: scripts/check_drawing_inputs.py
      provides: "Existing retirement, wiring, readback, manifest and BOM/CRLF checks, adapted to the tested selection helper"
  key_links:
    - from: src/screens/pld.lsp
      to: src/actions/boundary.lsp
      via: "Existing bolopdap route -> h566-op-bolopdap -> cp-bo-run DAP, unchanged"
    - from: src/functions/dap-trace.lsp
      to: src/functions/dap-topology.lsp
      via: "bucket-job -> tested anchor selector -> existing anchor/walk/area helpers over the full noded graph"
    - from: src/actions/boundary.lsp
      to: src/functions/dap-trace.lsp
      via: "Existing trace-jobs -> trace-taken -> trace-make lifecycle, unchanged"
---

<objective>
Fix the omitted left Bo K95 region at H5, Km35+500, without changing the right result or inventing geometry. The narrow candidate is anchor selection, not source tolerances or the greedy walk.

Purpose: A first-layer component can include a shared approach before a valid ring. Failure from that approach must not silently discard the component's usable ring.
Output: One localized production change, one runnable native regression, retained offline safety checks and narrowly corrected anchor documentation. This planner writes only this PLAN; it does not edit source, save/change a drawing, commit, update milestone files or stage screenshots/2.png.
</objective>

<execution_context>
Execute within the parent GSD quick workflow. All commands below assume the executing checkout root; resolve native load paths from that root, not the planner's checkout. No new dependencies or test framework.
</execution_context>

<context>
@CLAUDE.md
@.claude/CLAUDE.md
@.planning/STATE.md
@src/functions/dap-trace.lsp
@src/functions/dap-topology.lsp
@src/actions/boundary.lsp
@scripts/check_drawing_inputs.py
@README.md
@docs/autolisp.md

Planning baseline: da8b9ed620ee6ac1da2703d2bb2f8749953a0e66, branch fix/noi-net-thap. Initial status contained only the user's untracked screenshots/2.png. There is no usable remote/main baseline. Preserve user work; if execution starts on different source, reconcile before applying this plan.
</context>

<basis>
## Verified trace and evidence

- Entry: src/screens/main.lsp:136-183 receives the dialog request; src/screens/pld.lsp:12,27-64 routes bolopdap through the captured crossing selection to h566-op-bolopdap. src/actions/boundary.lsp:488 calls cp-bo-run with kind DAP.
- Selection: cp-bo-run:100-107 reads the ordered Bo K95 layer list; :168-207 resolves registered stations, gathers visible selected records using the authoritative GUI zone, retains station-circle candidates and calls cp-dap-trace-jobs. bc-gather uses its all-records result, so the frame-width filter is not the immediate explanation. cp-k98-buckets assigns nearest-station ownership before the trace.
- Geometry: src/functions/dap-trace.lsp:7-118 validates straight coplanar sources and nodes real contacts. src/functions/dap-topology.lsp:101-122 builds connected components using only atoms carrying the first selected layer. cp-dap-trace-anchor chooses one lexicographically smallest real atom.
- Confirmed code limitation: cp-dap-trace-bucket-job:137-154 selects exactly ONE anchor per component and tries only its two directions. A component producing no accepted walk at that anchor is never tried from another first-layer atom. cp-dap-trace-walk:29-38 rejects a cycle that returns to a vertex other than its starting vertex; it cannot turn a tail-started walk into the bounded ring encountered later. Another component's success prevents the bucket-level no-jobs diagnostic, making a partial omission silent.
- Output: boundary.lsp:214-217 resolves old-result ownership; :286-303 independently calls trace-taken and trace-make for every job. trace-taken compares normalized rings in the same station/space, not a station-wide single-output flag. trace-make checks exact vertices, type, plane, layer, ACI 3 and space and only cleans up proven owned output. The proposed change belongs before these stages.

## Actual AutoCAD inspection, read-only

An existing AutoCAD 2025 instance was inspected through GetActiveObject and COM property/GetXData reads only. Document identity TN_KM35-KM40_  TKKTPD.dwg matches original station TEXT EFB43, value Km 35 + 500.00, and neighboring TEXT EFB42, Cọc H5. Registration TAG 296BDDA records that station/source-guide pair, centre (439045.75420944765, 2443084.2769058659), radius 70 and source guide 2366D3F.

A complete ModelSpace read, filtered to the saved Bo K95 source layers and that station circle, found 18 source entities and one existing result, 296C67B on 566_LOPDAP. That result's X range is 439054.29076898942..439079.43182072951, on the right. All relevant layers were on/unfrozen, and all 19 entities were visible, straight, elevation zero, normal (0,0,1), and in the same owner space. No selection set, AutoLISP evaluation, globals, settings, geometry or DWG file was changed during planning.

Relevant left sources:

| Handle | Role observed in saved ordered input | Geometry evidence |
|---|---|---|
| 22A5294 | First layer, TK-DBO-1713-Mc taluy đắp | Open trough/stem: (439036.65816026024,2443084.0668726559) -> (439036.05816026026,2443083.666872656) -> (439035.25816026027,2443083.666872656) -> (439034.6581602603,2443084.0668726559), repeated vertices, then (439034.6581602603,2443084.4842719906). |
| 22A5292 | Selected shoulder, TK-DBO-1711-Mc lề đất | Joins the trough's right endpoint to (439037.21772237454,2443084.100446383). |
| 2742385 | Selected TK-DBO-1803-Mc kết cấu nền mã 3 | Starts at that shoulder endpoint and supplies the local side wall. |
| 296C678 | Selected H566_noinetthap | Shares the left approach/trough, then diverges at (439036.24540969857,2443083.7917056149) through (439036.55420944776,2443083.4829058656), (439036.95420944778,2443083.4829058656), (439037.35420944763,2443083.8829058656). |
| 22A5295 | Separate first-layer right component | Leads into the existing right-hand ring. |

The saved profile snapshot orders source layers as 1713, H566_noinetthap, 1803, 1711, 1801, with radius 70. This is saved-state evidence, NOT proof of current in-memory GUI inputs or loaded function revisions. The left raw first-layer component's smallest edge lies on its approach/stem, which is shared geometrically with the low-line source. This makes rejected-start/no-next-anchor the leading causal hypothesis. Exact post-noding anchor, both rejection reasons and the H5 native job result have NOT been executed or proven. Preserve ULP-level coordinate differences; do not infer exact contacts from pixels or normalize them to force this hypothesis.

Before/after inspection: ModelSpace.Count=202162, Saved=false, CMDACTIVE=0, CLAYER unchanged, OSMODE=16383, CMDECHO=0 and UNDOCTL=53. These observations establish inspection safety, not successful repair or complete drawing acceptance.

## Graph and regression limits

GitNexus was queried first and bound explicitly to autolisp. Its index is at 3330cdf, four commits behind the planning baseline; query returned files but no execution processes. context for trace-jobs and upstream impact for bucket-job, anchor, anchor-components, node and walk could not resolve the AutoLISP symbols and returned UNKNOWN. No reindex was performed because this planner may write only PLAN. Text callers were therefore checked against the live tree:

| Symbol | Actual production caller(s) |
|---|---|
| cp-dap-trace-bucket-job | cp-dap-trace-jobs only |
| cp-dap-trace-anchor, cp-dap-trace-anchor-components, cp-dap-trace-walk | cp-dap-trace-bucket-job only, before the proposed helper extraction |
| cp-dap-trace-jobs, cp-dap-trace-taken, cp-dap-trace-make | cp-bo-run only |
| cp-bo-run | h566-op-cpdg, h566-op-bok98, h566-op-bolopdap |

UNKNOWN is unresolved graph coverage, not LOW risk or evidence of no callers. Do not change the shared cp-bo-run lifecycle or topology helpers for this fix.

The live scripts directory contains scripts/check_drawing_inputs.py; it was read completely and python -I -X utf8 scripts/check_drawing_inputs.py passed all nine SOURCE-CONTRACT checks at the planning baseline. It does not execute AutoLISP and cannot detect this omitted ring. There is no pytest suite or existing K95 behavioral runner; do not use the stale configured pytest command or add pip/uv dependencies. The existing PowerShell/GetActiveObject native pattern from quick 261031-tf1 can be reused without Python COM packages.
</basis>

<execution_update>
Native H5 inspection on resume confirmed the original left anchor rejects one direction as self-intersecting and the other as counterclockwise. Trying every subsequent clockwise walk indiscriminately selected a generated triangle (area -0.125220) before the actual source-closed left ring (area -0.392102). Therefore Task 1 step 5 is narrowed: preserve an already-valid canonical walk, including its existing endpoint exception, but require every retried anchor to return a source-closed ring (no generated closure). This uses the same full graph and unchanged walker; it does not add face enumeration or alter tolerances.

The native fixture uses exact-valued real coordinates, as AutoCAD source reads do: left A=(0.0,1.0), B=(1.0,0.0), C=(2.0,0.0), D=(2.0,2.0). The curved tail exposes an inadmissible generated fallback. The canonical open-endpoint control is L=(40.0,0.0), M=(40.0,4.0), N=(46.0,4.0), so its orientation is clockwise. Both source order AND endpoint direction are reversed in the permutation check. These corrections are test-fixture fixes, not changes to noding or walk policy.
</execution_update>

<tasks>

<task type="tracer" tdd="true">
  <name>Task 1: Restore the left-ring selection path with a native failing regression and narrow anchor fallback</name>
  <precondition>An existing AutoCAD desktop document is available through GetActiveObject, CMDACTIVE is zero and GetAcadState().IsQuiescent is true; native verification must not create a host or open/save/close a drawing.</precondition>
  <files>src/functions/dap-trace.lsp, scripts/check_k95_anchor.ps1, scripts/check_drawing_inputs.py</files>
  <read_first>src/functions/dap-trace.lsp; src/functions/dap-topology.lsp; src/functions/bocat-records.lsp; src/functions/registration-box.lsp; src/utils/entities.lsp; scripts/check_drawing_inputs.py. Recheck current callers and baseline before edits; the evidence above records where the missing-anchor decision occurs.</read_first>
  <behavior>
    - Use exact integer-coordinate synthetic geometry, explicitly labeled synthetic rather than traced from the screenshot. First-layer left chain A=(0,0), B=(1,0), C=(2,0), D=(2,2); other selected source chain D -> E=(4,2) -> F=(4,0) -> C. A-B is the smallest anchor but lies on the tail. Its two walks cannot return an accepted clockwise ring to their starting vertex. The later real anchor C-D must yield exactly C,D,E,F, signed area -4, reason source-closed and no generated closure.
    - In the same graph add an independent right first-layer edge G=(10,0) -> H=(10,2), with other source chain H -> I=(12,2) -> J=(12,0) -> G. Old behavior finds only this right ring; corrected selection finds one ring in each component and preserves the exact right ring and its source metadata.
    - Reversed source order and reversed source endpoint order yield the same normalized ring set. A previously valid canonical anchor still wins; do not enumerate additional faces or prefer a larger area.
    - A collinear open first-layer chain yields no ring after exhausting real anchors. No new closure is introduced to rescue a failed intermediate cycle. Retain the existing degree-one endpoint closure contract, including its non-source metadata and real-only used-atom list, on an already-valid open L-shaped DAP example.
    - The bucket consumes the production selector's returned anchor record and walk without changing the seven-field job layout, deduplication, elevation or ownership checks.
  </behavior>
  <action>
    1. Confirm the execution baseline and preserve screenshots/2.png. Before every existing-symbol edit run upstream GitNexus impact against the executing checkout. Resolve UNKNOWN with exact text caller search and report its coverage limits; warn/stop on HIGH or CRITICAL risk as required by project rules. For the new helper confirm it does not already exist. Do not reindex in a way that edits project instructions.
    2. Move the existing two-direction selection block, initially WITHOUT changing its behavior, into one small pure helper cp-dap-trace-pick with arguments comp, first, edges. Its result is nil, or a two-element list containing the selected source anchor record and the full existing walk result. Initially it still tries just the canonical anchor. Wire cp-dap-trace-bucket-job through this helper and use the returned record at job index 2. Keep the remaining job fields, per-component iteration, ring deduplication and failure diagnostics intact. This extraction exists solely to test the actual selection decision without creating drawing fixtures or replacing host functions.
    3. Create ONE runnable script, scripts/check_k95_anchor.ps1, using the existing native verification pattern: GetActiveObject only, reject a busy host, resolve each load from the current checkout, send a localized AutoLISP lambda, receive an aggregate result via a unique temporary result file, timeout in 30 seconds and fail explicitly on missing result, exception or state change. Load only src/utils/entities.lsp, src/functions/bocat-records.lsp, src/functions/registration-box.lsp, src/functions/dap-topology.lsp and src/functions/dap-trace.lsp; these have no GUI/settings startup invocation. Build test atoms through the real trace-add-edge/trace-node helpers, get components through the real anchor-components helper and invoke the production trace-pick/walk functions. Put the small fixtures directly in the script's AutoLISP expression; no Python geometry port, evaluator, stubbed geometry function or test framework. Localize all fixture variables and diagnostic globals. Never invoke entmake, entmod, entdel, H566, boundary actions, view commands, setvar or setenv in this computational check.
    4. Preserve the source-contract check's intent when moving the selection block: in check_role_veto_removed, keep the retired-role checks on the bucket, require its real selector call, and check the existing direct walk, negative-area, picked-walk and canonical-direction expressions in the selector's form instead of demanding they remain textually inside the bucket. Keep every unrelated existing check. Run the new native fixture with H566_EXPECT_DEMO=FAIL before changing the selection policy. Accept RED only when valid-canonical/right controls pass and the tail case specifically reports the missing left ring; a load error or undefined helper is not RED. If that does not reproduce the mechanism, stop and report the discrepancy instead of applying a speculative fix.
    5. In trace-pick, retain a candidate list initialized from comp. Use the existing cp-dap-trace-anchor to pick the smallest remaining first-layer atom. Try its two directions in the current order with the unchanged FULL edges argument to trace-walk. If neither gives an accepted clockwise walk, remove only that candidate from the candidate list and try the next. Never remove an edge from the traversal graph or retry a different branch inside a walk. Stop immediately at the first success; return its actual anchor record and unmodified walk. Return nil only after all eligible real anchors fail. Keep one accepted ring per component. Reuse existing helpers; do not add a face/union engine or change cp-dap-trace-next, node, contacts, simple-p, tolerance literals or endpoint-closure rules.
    6. Keep all new locals declared after slash. Preserve UTF-8 with exactly one BOM and CRLF in the modified LSP, without unrelated reformatting. Run the native command again with default expected PASS. Compare document identity, ModelSpace count, Saved, CLAYER, OSMODE, CMDECHO, UNDOCTL and view before/after; do not attempt restoration by drawing commands when a guard fails. Native computation must stay distinct from H5 job/drawing acceptance below.
  </action>
  <verify>
    <automated>powershell.exe -NoProfile -NonInteractive -File scripts/check_k95_anchor.ps1 && python -I -X utf8 scripts/check_drawing_inputs.py --live-only</automated>
    <human-check>At the end-of-phase H5 check, first perform a read-only native job inspection with diagnostic globals dynamically localized: record the actual noded left anchor, both original rejection reasons, selected fallback anchor and resulting jobs. Use the current ordered GUI inputs and real source records, not pixel-derived points. Confirm that the newly selected left walk is source-closed. If H5 is still omitted, or fails at collection/noding/space rather than anchor choice, report that evidence and revisit this localized hypothesis; do not compensate with tolerances, fake edges or all-face enumeration.</human-check>
  </verify>
  <done>The production selector is wired into the bucket; the native tail regression has genuine RED then GREEN, both component rings are selected, the right control is unchanged, failed candidates do not alter topology, and drawing-state guards pass. Native host unavailability or H5 disagreement is explicitly unresolved, never reported as successful H5 acceptance.</done>
</task>

<task type="auto">
  <name>Task 2: Verify integration and drawing safety, and correct the narrow anchor contract</name>
  <files>README.md, docs/autolisp.md</files>
  <action>
    1. Update only README's affected DAP anchor paragraph, its affected dap-trace module count if necessary, and a short verification instruction. Canonical smallest anchor remains first; after both directions fail, subsequent real first-layer anchors are tried in canonical order, still accepting at most one clockwise ring per component. Add the single native script command and identify it as native computation, not drawing/Undo acceptance. Add one concise anchor-tail lesson to docs/autolisp.md. Preserve the documented greedy next-edge policy, endpoint exception and all retired-input behavior.
    2. Run the native regression and complete existing Python source-contract check. Review the diff against the fixed planning baseline, not just the working diff after an executor commit. Only the listed production file, two scripts and two focused documentation files may change. In particular preserve the loader/46-module manifest, sole public H566 command, GUI and selected-source scope, low-line implementation and previous tests, DAP topology module, CPDG/K98 behavior and shared Undo/error lifecycle. The pre-existing static check passed at the planning baseline; its passing again is compatibility evidence only, not the new behavioral proof.
    3. Complete the end-of-phase native/human check below when the user can supply a disposable drawing copy and confirm the actual input list. Do not operate the public drawing action on the original during automated verification. Record actual job and UAT findings separately from fixture PASS; retain pending status for anything not run. Never stage screenshots/2.png or copy DWG/snapshot dumps into the commit. Before any later commit allowed by the parent workflow, run node .gitnexus/run.cjs detect-changes --scope all --repo . against this checkout. Re-run partial/truncated results; unsupported AutoLISP/UNKNOWN is not an all-clear, so also inspect the source diff and text caller coverage. Do not change Git or GSD configuration.
  </action>
  <verify>
    <automated>python -I -X utf8 scripts/check_drawing_inputs.py && powershell.exe -NoProfile -NonInteractive -File scripts/check_k95_anchor.ps1 && git diff --check da8b9ed620ee6ac1da2703d2bb2f8749953a0e66 && git diff --exit-code da8b9ed620ee6ac1da2703d2bb2f8749953a0e66 -- src/actions/boundary.lsp src/functions/dap-topology.lsp src/screens src/inputs src/utils src/hoang_566.lsp src/hoang_566.dcl src/functions/lowline-run.lsp src/functions/trim-repair.lsp</automated>
    <human-check>On a user-opened disposable copy, APPLOAD the executing checkout entry and use H566 -> Vẽ hình -> Bo K95 with the confirmed ordered layers and the H5 selection including its registration marker. With pre-existing right contour 296C67B retained, expect one newly created left contour on 566_LOPDAP, ACI 3, following the actual source ring; do not delete/rebuild the right contour to make the test pass. If starting without either result, expect both sides. Compare relevant source entities, pre-existing output, current layer and system variables before/after. Immediately after the creation run, one U must remove only this run's new entities and preserve the old right result and source. Then recreate once and rerun to verify no duplicate ring. Do not save the DWG or alter trust/Undo settings. Obtain user confirmation of the left region; otherwise mark H5 visual/Undo acceptance pending, even if native fixture computations pass.</human-check>
  </verify>
  <done>All automated checks pass; the diff remains within the allowlist and source formatting contract; documentation matches actual anchor fallback. Real H5 geometry, rerun and one-U results are recorded with their actual evidence or explicitly pending, without claiming that static checks or a synthetic fixture validate the full drawing.</done>
</task>

</tasks>

<threat_model>
ASVS level 1; unresolved HIGH/CRITICAL threats block acceptance.

| Boundary | Protection |
|---|---|
| Selected drawing entities -> trace graph | Existing visible-layer, circle, station, plane and space gates remain unchanged; no coordinate inflation or inferred bridge. |
| Accepted job -> drawing mutation | Existing trace-taken/trace-make readback and owned Undo lifecycle remain unchanged. Native regression is computation-only. |
| Native regression -> user's AutoCAD session | Attach only to an existing idle host, localize test state, bound execution and compare drawing/session state. |

| Threat ID | Category | Component | Severity | Disposition | Mitigation Plan |
|---|---|---|---|---|---|
| T-261101-ncc-01 | Tampering | Anchor fallback | high | mitigate | Retry only real first-layer atoms on the unchanged full graph; retain the original walk and acceptance rules. Require tail/right/no-ring native controls. |
| T-261101-ncc-02 | Tampering | Source, prior output, Undo ownership | high | mitigate | Do not edit the output/lifecycle modules; preserve exact readback and same-ring suppression; verify source preservation and one-U on a disposable copy. |
| T-261101-ncc-03 | Tampering | Native test host | high | mitigate | No new host, drawing command, system-variable write or GUI/settings startup; timeout and before/after guards fail closed without automatic CAD cleanup. |
| T-261101-ncc-04 | Repudiation | Evidence and unsupported graph coverage | medium | mitigate | Record UNKNOWN and exact text callers, require a real intended RED, and separate fixture/native-job/UAT evidence. Keep the user's screenshot untracked. |
| T-261101-ncc-SC | Tampering | Package installation | high | mitigate | No installs or new dependencies are authorized; use existing PowerShell, AutoCAD and Python only. |
</threat_model>

<verification>
One plan, one wave; Task 2 depends on the selection and regression delivered in Task 1. No parallel writers. Estimate calibration returned factor 1, sample_count 0, confidence low.

Planning baselines actually run: python -I -X utf8 scripts/check_drawing_inputs.py -> nine source-contract checks PASS; git diff --check against da8b9ed -> PASS; the unchanged-source diff command -> PASS. scripts/check_k95_anchor.ps1 does not yet exist and must be created before native RED/GREEN. No native behavior or drawing-action validation was run by this planner.

## Multi-source coverage audit

| Source | Item | Coverage |
|---|---|---|
| GOAL | Quick request: omitted left Bo K95 at H5; preserve the working right side | Task 1 native tail/right slice; Task 2 actual H5 check |
| GOAL | ROADMAP Phase 1 low-line goal | Excluded: this quick task is separate, not completion of the low-line milestone; no ROADMAP update |
| REQ | SAFE-01, SAFE-02, SAFE-03 safety invariants | Unchanged source/output/layer/owned-Undo contracts; Tasks 1-2 guards and end-of-phase check |
| REQ | TEST-01 regression/evidence discipline | One actual AutoLISP runner; retained prior code/tests; clear native-vs-static-vs-UAT distinction |
| REQ | LOW-01 and LOW-02 milestone delivery | Excluded: assigned to the separate low-line phase, not silently claimed by this K95 quick fix; their source code remains unchanged |
| RESEARCH | No quick RESEARCH artifact supplied | Not applicable; live code, actual read-only geometry and existing checker inspected directly |
| CONTEXT | No CONTEXT.md or D-NN decisions supplied | No decisions invented; quick constraints implemented: minimal scope, actual caller trace, no bridge/tolerance inflation, no new public command, BOM/CRLF and screenshot/source safety |

Inline contributions: no external-service integration or schema files are in scope; no API/schema scaffolding is needed. The quick assumption-delta lookup returned phase_unresolved, not a negative finding. This change retains the one-ring-per-component identity and existing input list.
</verification>

<success_criteria>
- The tail-start mechanism fails under the unchanged canonical policy and passes through the production fallback, without changing successful canonical/right controls.
- The selected anchor's provenance reaches the unchanged DAP job/output path; first-layer ordering, greedy direction and one-ring-per-component behavior remain explicit.
- No production module except dap-trace.lsp changes, no source geometry or existing output is edited by the fix, and no tolerance or synthetic intermediate connection is introduced.
- Native fixture PASS is not advertised as H5 visual acceptance. H5 source-closed left job, prior-right preservation, rerun and one-U are verified separately or remain explicitly pending.
</success_criteria>

<output>
The parent quick executor records implementation, exact commands, actual RED/GREEN, graph limitations and remaining native acceptance in .planning/quick/261101-ncc-fix-bo-k95-missing-left-boundary-at-sect/261101-ncc-SUMMARY.md. Leave screenshots/2.png untouched and out of any commit. This planning run creates only .planning/quick/261101-ncc-fix-bo-k95-missing-left-boundary-at-sect/261101-ncc-PLAN.md and makes no commit.
</output>
