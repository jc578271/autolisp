---
phase: quick-261103-qkf
plan: "01"
type: execute
wave: 1
depends_on: []
files_modified:
  - src/functions/trim-repair.lsp
  - src/functions/lowline-run.lsp
  - src/actions/danhcap.lsp
  - src/inputs/keys.lsp
  - src/screens/pld.lsp
  - src/hoang_566.dcl
  - scripts/check_finish_line.py
autonomous: true
requirements: [LOW-01, LOW-02, SAFE-01, SAFE-02, SAFE-03, TEST-01]
estimate:
  tokens: 24000
  raw_tokens: 24000
  tasks: 2
  confidence: low
must_haves:
  truths:
    - "H566 > Vẽ hình exposes an independent multi-layer Đường hoàn thiện field with the existing count, layer-list, add/remove/clear, and settings persistence behavior."
    - "Đường hoàn thiện uses the existing leftmost-source-point to component-maximum-X walk, choosing the first eligible ray CLOCKWISE from the reverse incoming heading at every junction."
    - "Nối nét thấp retains its CCW rule, existing helper signatures, short source vertices, direct-source-edge proof, disconnected-component behavior, and green output."
    - "Finish output is an open ByLayer polyline on exact layer H566_duonghoanthien, whose visible color is red ACI 1; low-line remains H566_noinetthap, green ACI 3."
    - "Both operations preserve source entities and CLAYER, never save a DWG, and own only their own Undo group; one U reverses a successful run."
    - "One dependency-free runnable check exercises production AutoLISP geometry and native output, checks GUI/source contracts and BOM/CRLF, and distinguishes these results from desktop GUI/Undo UAT."
  artifacts:
    - path: src/functions/trim-repair.lsp
      provides: "Shared angular selector with a locally scoped CW variant and unchanged CCW default"
    - path: src/functions/lowline-run.lsp
      provides: "Unchanged source graph and direct-edge guards, plus a layer-parameterized output writer retaining tb-red-poly compatibility"
    - path: src/actions/danhcap.lsp
      provides: "One shared run lifecycle behind existing low-line and new finish-line operation wrappers"
    - path: src/inputs/keys.lsp
      provides: "Canonical finish label in common and multi-layer registries"
    - path: src/screens/pld.lsp
      provides: "Finish field fill/callback and dedicated operation dispatch through the existing capture path"
    - path: src/hoang_566.dcl
      provides: "Finish layer-count row and operation button in kcs_gui"
    - path: scripts/check_finish_line.py
      provides: "Single stdlib regression entry point with isolated native AutoLISP execution"
  key_links:
    - from: src/hoang_566.dcl
      to: src/screens/pld.lsp
      via: "f_duonghoanthien layer-list callback and op_duonghoanthien operation callback"
    - from: src/inputs/keys.lsp
      to: src/screens/snapshot.lsp
      via: "gui-common-keys drives existing snapshot save/validation/load; gui-multi-keys authorizes the existing layer subdialog"
    - from: src/screens/pld.lsp
      to: src/actions/danhcap.lsp
      via: "gui-op accepts duonghoanthien and invokes h566-op-duonghoanthien only after gui-capture establishes the authoritative zone"
    - from: src/actions/danhcap.lsp
      to: src/functions/trim-repair.lsp
      via: "tb-trace-run binds its own *tb-clockwise* mode before tb-low-paths -> tb-low-one -> tb-walk -> tb-best"
    - from: src/actions/danhcap.lsp
      to: src/functions/lowline-run.lsp
      via: "h566-fixed-layer establishes the selected exact layer/ACI before tb-path-poly emits ByLayer output"
---

<objective>
Add the requested clockwise Đường hoàn thiện operation to H566 Vẽ hình by extending the existing low-line path, not copying its geometry or operation lifecycle. Keep Nối nét thấp green and behaviorally unchanged.

Purpose: trace the other requested junction sweep on independently selected source layers while retaining connectivity and drawing safety.
Output: six narrowly edited runtime files and one runnable regression script. This quick request authorizes the finish-line addition beyond the older bug-only roadmap; it does not authorize unrelated feature work.
</objective>

<execution_context>
Execute this single quick plan sequentially in the current checkout: Task 1 then Task 2. No worktree, branch, staging, or commit operations. Preserve the user's pre-existing change to .planning/STATE.md byte-for-byte; do not update STATE, ROADMAP, configuration, or other planning artifacts. Do not install packages or change AutoCAD security settings.

Follow CLAUDE.md and .claude/CLAUDE.md. Apply .claude/skills/gitnexus-impact-analysis/SKILL.md before production edits. All commands below assume the repository root. Preserve exactly one UTF-8 BOM and CRLF in edited LSP/DCL; AutoLISP string literals remain legacy-safe ASCII with single-backslash Unicode escapes, while DCL labels remain UTF-8 Vietnamese.
</execution_context>

<context>
@.planning/PROJECT.md
@.planning/STATE.md
@src/functions/trim-repair.lsp
@src/functions/lowline-run.lsp
@src/actions/danhcap.lsp
@src/inputs/keys.lsp
@src/screens/pld.lsp
@src/hoang_566.dcl
@src/screens/main.lsp
@src/screens/layers.lsp
@src/screens/snapshot.lsp
@src/inputs/layers.lsp
@src/inputs/region.lsp
@scripts/check_drawing_inputs.py
@scripts/check_legacy_source.py

Planning discovery: Level 0, established AutoLISP/DCL patterns only; no new dependency or external integration. Estimate calibration returned factor 1, sample_count 0, confidence low.

Graph evidence, not an all-clear: bound repository autolisp; index dfcf7b8 is two commits behind the current tree, FTS is unavailable, and AutoLISP symbol relationships are unresolved. Earlier low-line query returned no results and context tb-low-one was not found. Planning-time impact of tb-low-one, tb-best, gui-op, and h566-op-danhcap returned target-not-found with risk UNKNOWN. File impacts for trim-repair, lowline-run, danhcap, keys, pld, and the DCL returned impactedCount 0, affected_processes [], risk UNKNOWN. Do not read those zeros as unused code. Re-run file AND changed-symbol upstream impacts immediately before edits, report HIGH/CRITICAL warnings, and confirm unknown/unindexed references with text search across all src LSP/DCL, including quoted callback strings and loader entries. Do not reindex or alter instruction files as part of this quick change.

Confirmed current callers and contracts:
- src/screens/main.lsp: c:H566 handles the literal request from gui-request; layers goes to gui-lay-loop and op goes to gui-op after saving settings.
- src/screens/pld.lsp: gui-actions binds f_noinet to the layer list and op_danhcap to the dedicated danhcap operation. gui-fill fills its count; gui-op captures the window and calls h566-op-danhcap. There is no generic draw-all action: mirror this dedicated-button pattern for the new independent field.
- src/inputs/keys.lsp: gui-common-keys feeds generic field handling and gui-snap-save/gui-snap-ok/gui-snap-load; gui-multi-keys authorizes gui-lay-loop. Existing add/remove/clear and old-snapshot replacement already work through those registries. No edits to snapshot, main, input-layer, or layer-dialog modules are required.
- src/actions/danhcap.lsp: h566-op-danhcap() is the production tb-low-paths(items,tol) caller; it collects only captured/visible sources inside the existing registered-station/radius scope, writes with h566-fixed-layer("H566_noinetthap",3) and tb-red-poly(ed,pts,256), and saves only its own input list.
- src/functions/lowline-run.lsp: tb-low-paths(items,tol) -> tb-low-one(items,tol) -> tb-walk(reps,edges,comp,start,tol). tb-end-link-p(raw,a,q,eps) proves an actual raw source edge, with 1e-6 at the near-end suppression checks.
- src/functions/trim-repair.lsp: tb-walk is the only production tb-best(cands,dir,tol) caller. tb-start chooses minimum X then minimum Y, and tb-walk starts with dir=(1,0), stops at that connected component's maximum X, handles dead-end backtracking, and caps directed-edge traversal. Its append epsilon is 1e-6, not topology tol=0.05.
- tb-red-poly(ed,pts,col) currently has one production caller in danhcap. h566-fixed-layer(layer,aci), defined in src/actions/bienk98.lsp, is also used by K98 and dongtk; reuse it unchanged. It clears stale layer TrueColor via the ACI setter/readback and refuses unusable layers. Never change the global material palette to implement finish red.
- Existing helper tb-noi-lab() lives in src/screens/main.lsp and also has station demo callers. Keep it and all existing helper arities intact.

Tooling baseline actually checked during planning: Python 3.12.10, Node 24.15.0, Windows PowerShell, and uv are available. AutoCAD 2025 desktop and Core Console binaries are installed; an existing desktop acad process is running, but was not contacted or modified. Python win32com is not installed. No pytest suite or documented check_low_line.py exists. python -B scripts/check_drawing_inputs.py passed 9 offline source-contract checks; python -B scripts/check_legacy_source.py passed portable-literal/encoding checks. Neither command executed AutoCAD in this planning session. scripts/check_finish_line.py is MISSING before implementation, so no finish-line test pass is claimed.
</context>

<tasks>

<task type="tracer" tdd="true">
  <name>Task 1: Prove a clockwise trace through the shared operation, walk, and native output path</name>
  <files>src/functions/trim-repair.lsp, src/functions/lowline-run.lsp, src/actions/danhcap.lsp, scripts/check_finish_line.py</files>
  <read_first>src/functions/trim-repair.lsp, src/functions/lowline-run.lsp, src/actions/danhcap.lsp, src/actions/bienk98.lsp (h566-fixed-layer), src/actions/boundary.lsp (cp-undo-ready and cp-undo-close), scripts/check_drawing_inputs.py, scripts/check_legacy_source.py</read_first>
  <behavior>
    - Use lead (0,0)->(2,0), upper (2,0)->(3,1)->(4,0), and lower (2,0)->(3,-1)->(4,0), all Z=0: CCW selects the lower branch and CW selects the upper branch. Both paths start at (0,0) and end at (4,0), including when source vertex order is reversed.
    - With an incoming northward vector and eligible east/west rays, CW from the reverse southward ray chooses west, not the east ray that a forward-heading sweep would choose. Include wraparound at zero and the unchanged equal-angle tie rule.
    - Existing tb-low-demo returns T before and after invoking CW; its short-riser, corner, true-crossing, near-contact, dead-end-return, and disjoint cases remain intact. No direction flag leaks into subsequent low-line calls or after an error.
    - Separated source components remain separate paths, including overlapping XY bounds with no real contact; no output segment bridges their gap. tb-end-link-p accepts a genuine direct edge in either orientation and refuses merely-near endpoints or indirect connectivity.
    - Native output vertices match the computed path and remain open. Finish targets H566_duonghoanthien/ACI 1; low-line targets H566_noinetthap/ACI 3. Entities use DXF 62=256 and do not inherit source TrueColor. Source entities and CLAYER remain unchanged.
  </behavior>
  <action>
First create scripts/check_finish_line.py and run its failing finish-geometry assertions before changing production behavior. This is the plan's Wave 0 check creation, inside this task rather than a separate scaffold plan. Use only Python stdlib and existing check_drawing_inputs helpers for source loading, form extraction, balance, and encoding; do not port the geometry to Python. Give the one script an --engine-only selection for this task and a full default selection for Task 2, plus --native to request actual AutoLISP execution. Resolve the installed Core Console executable from the host installation at execution time; do not embed a machine-absolute path in the command. Launch one isolated Core Console process with a new temporary profile, unsaved disposable document, generated test LISP/SCR, bounded timeout, and machine-readable result file. No attachment to the already-open desktop drawing, no user-profile changes, no trusted-path/security relaxation, no DWG saves. Missing executable/license, timeout, load failure, missing result, or nil/exception from a required assertion is not PASS; report native PENDING/unavailable distinctly and return a nonzero status. Reuse the existing full-loader smoke pattern where supported; all tested geometry/writer definitions must be the actual checkout's AutoLISP, not copied implementations.

Keep tb-best(cands,dir,tol), tb-walk, tb-low-paths, tb-low-one and tb-end-link-p signatures. Extend tb-best only at angular sweep calculation: retain back=angle(dir,(0,0)), the reverse of the actual incoming vector. For CCW keep outgoing-angle minus back; for CW use back minus outgoing-angle. Normalize to [0,2*pi) and retain minimum sweep and the existing tb-low-p tie-break. Do not reverse candidate lists, reverse the finished path, choose globally highest Y, or change the initial +X heading. Use a single dynamically scoped *tb-clockwise* flag, default nil, bound locally by the shared run and by a small test invocation wrapper; never persist or assign it as session state. Leave graph construction, 0.05 topology tolerance, 1e-6 append/direct-edge checks, source-corner suppression, component bounds, source IDs, backtracking and directed-edge cap unchanged.

In lowline-run, extract the current entity builder into tb-path-poly(ed,pts,col,layer). It must use the explicit destination layer, retain elevation and header ordering, create an open straight LWPOLYLINE, and copy neither source ACI nor TrueColor into the output. Keep tb-h566-lay layer creation inside the existing at-least-two-points guard, so invalid input still creates neither layer nor entity. Retain tb-red-poly(ed,pts,col) as a wrapper targeting H566_noinetthap with the same return behavior. Do not add a module or alter the loader manifest.

In danhcap, extract the current operation body once into tb-trace-run(clockwise), keeping h566-op-danhcap() as its nil-mode wrapper and adding h566-op-duonghoanthien() as its T-mode wrapper. Bind *tb-clockwise* locally for the duration of this shared run. Select the input label, destination and ACI together: low-line uses tb-noi-lab(), H566_noinetthap, 3; finish uses the canonical escaped literal for Đường hoàn thiện, H566_duonghoanthien, 1. Keep that literal consistent with the GUI key added in Task 2. Route both through the same selection, station/radius filtering, tb-low-paths call and tb-path-poly writer, always ByLayer 256 after successful h566-fixed-layer for that operation's destination. Save the accepted layers back under the selected input key, not always tb-noi-lab. Parameterize only operation-specific prompt/result labels and layer text so finish never reports the old destination. Preserve non-GUI body behavior, source visibility/type/wildcard checks and cancellation handling; do not add a public c: command.

Carry the lifecycle into this shared body, not a second copied handler. Gate a new group with idle CMDACTIVE and cp-undo-ready(UNDOCTL), confirm the group opened before claiming uopen, and refuse an existing/disabled group before output edits. Reuse cp-undo-close for owned-group closure; never End/U a foreign group or cancel a busy host. Snapshot the destination layer DXF record and entlast before output mutations; use their current values on idle exit/error to determine whether the owned layer or output actually changed before requesting rollback, rather than treating an open empty group as a reason to undo prior user work. Keep CLAYER untouched and restore OSMODE, CMDECHO, prior *error* and GUI scope on existing exit paths. Do not edit/delete sources or invoke DWG open/save commands.

The script's engine selection must run the behaviors above in native AutoLISP, including the existing tb-low-demo explicitly returning T. It may use source-contract assertions for the action's COM-only h566-fixed-layer calls/ACI arguments and Undo guards; make that boundary explicit. Core Console can execute geometry and entmake/readback but cannot verify desktop ActiveX layer normalization or DCL interaction. Do not replace COM calls with test doubles and then claim those host integrations passed. Keep real layer-color normalization, whole-operation Undo and desktop GUI acceptance in Task 2's human-check if a safe desktop fixture is unavailable.
  </action>
  <verify>
    <automated>python -B scripts/check_finish_line.py --native --engine-only</automated>
    Baseline: the script is absent before Task 1; create it first and observe RED for missing finish behavior. Record actual native results separately from offline contracts. No source-count grep is used as geometry evidence.
  </verify>
  <done>The CW variant is callable through h566-op-duonghoanthien without duplicating the low-line engine, existing signatures/default CCW behavior are retained, and the new checker exercises actual native geometry/output with honest host-coverage limits. Existing low-line output remains green; finish output is red on its exact separate layer.</done>
</task>

<task type="auto">
  <name>Task 2: Expose the independent multi-layer finish input and its existing-pattern Vẽ hình action</name>
  <files>src/inputs/keys.lsp, src/screens/pld.lsp, src/hoang_566.dcl</files>
  <read_first>src/inputs/keys.lsp, src/screens/pld.lsp, src/hoang_566.dcl, src/screens/main.lsp, src/screens/layers.lsp, src/screens/snapshot.lsp, src/inputs/layers.lsp, src/inputs/region.lsp, scripts/check_finish_line.py</read_first>
  <action>
Run file/symbol impacts for gui-common-keys, gui-multi-keys, gui-actions, gui-fill and gui-op before edits, then confirm text callers and literal callback keys because graph coverage is UNKNOWN. Add the legacy-safe escaped label Đường hoàn thiện directly to gui-common-keys and gui-multi-keys, adjacent to the existing low-line entry. Do not rename tb-noi-lab, add a redundant label-helper module, change the snapshot schema, or edit the generic snapshot/list/capture modules. Their current registries already supply persistence, old-snapshot clearing, add/remove/clear, validation and count behavior.

In kcs_gui, add one row immediately after Nối nét thấp with exact visible label Đường hoàn thiện and count list_box key f_duonghoanthien; match the existing widths, two-line fixed-height single-click count control and layer suffix. Add a dedicated button op_duonghoanthien with that visible label using the existing operation layout. Nối nét thấp already has its own op_danhcap button, so mirror that pattern rather than introduce a draw-all action or silently run both lists together. Keep all existing controls, dialogs and tab behavior.

In gui-actions, bind f_duonghoanthien with the same literal gui-request("pld", canonical finish label, "layers") protocol as f_noinet, and bind op_duonghoanthien to gui-request("pld","duonghoanthien","op"). Do not construct executable callback strings from layer names. In gui-fill, fill the new count through gui-lay-count-fill using that same canonical finish label. Add duonghoanthien to gui-op's allowlist and an explicit branch invoking h566-op-duonghoanthien. Retain the current getpoint/getcorner -> gui-capture -> GUI scope -> operation -> scope-clear order and the existing CPDG fallback only for its own recognized key; no global-selection fallback for finish. The shared action must still require exactly the low-line registered-station/radius and visible captured-source scope.

Run the full selection of the same checker created in Task 1. Its full source-contract checks must trace DCL keys to callbacks/fill, common/multi registries, generic layer-list and snapshot consumers, operation allowlist/dispatch, selected input key, captured-zone/station filters, correct shared engine/writer calls and both exact layer/ACI pairs. In the isolated native process, evaluate actual registered field/operation callback strings with only the existing smoke-test DCL callback-recording seams; assert their literal request tuples, multi-layer count/dedup and snapshot round-trip/clear behavior. Check all edited runtime files for exactly one BOM, CRLF-only newlines, balance and portable LSP literals, and confirm the loader manifest and sole c:H566 public command remain unchanged. Keep GUI contract/native math/native writer results explicitly separate from actual desktop UI or ActiveX/Undo UAT. Re-run the two existing baseline commands. Finish with git diff --check and a scope/status inspection proving only the six runtime files plus the new checker changed and the original STATE change was not touched. Do not stage or commit.
  </action>
  <verify>
    <automated>python -B scripts/check_finish_line.py --native && python -B scripts/check_drawing_inputs.py && python -B scripts/check_legacy_source.py && git diff --check</automated>
    <human-check>
Only if a safe, disposable desktop fixture is available, APPLOAD the checkout entry and use H566 > Vẽ hình: select at least two finish source layers through the new count/list; add/remove/clear and reopen to check persistence; keep a distinct low-line list and prove neither action consumes/overwrites the other. With the same connected branched fixture and valid existing station registration/radius, finish chooses the CW branch and low-line the CCW branch, both left-to-right. Confirm exact output layer names, red ACI 1 versus green ACI 3 and ByLayer entities, including an already-existing destination with stale TrueColor. Confirm source handles/data and CLAYER unchanged, cancellation/no-path/blocked-destination safe, a foreign Undo group refused, and one U removes only that run's output/layer changes. Never use the existing live user drawing as an automated test target or save a DWG. If no safe fixture/desktop automation is available, report desktop DCL/ActiveX/Undo UAT PENDING with these steps; installation of AutoCAD alone is not UAT evidence.
    </human-check>
  </verify>
  <done>The independent finish field and dedicated action are reachable from H566 Vẽ hình through the existing generic layer-list/settings/capture path. The one full checker covers geometry, GUI wiring, exact colors and source format; existing regressions remain green. Actual test results and any pending desktop UAT are reported without upgrading static/Core Console checks to full drawing acceptance.</done>
</task>

</tasks>

<dependency_graph>
Task 1 needs existing low-line helpers and host checker patterns; creates the shared CW run/writer and the regression entry point. Task 2 needs Task 1's h566-op-duonghoanthien and checker; creates the reachable GUI input/action and runs full coverage. Both tasks have no blocking human checkpoint; end-of-task desktop UAT may be explicitly pending. One plan, one wave, strictly sequential execution.
</dependency_graph>

<threat_model>
ASVS level 1; block on unresolved high/critical threats. No network/database/package integration.

## Trust Boundaries

| Boundary | Description |
|----------|-------------|
| DCL/snapshot -> source selection | User-controlled layer lists and requests must retain whitelist, type, wildcard, visible/captured-zone and station/radius validation. |
| Source geometry -> output DWG | Angular choice must not bypass source connectivity or allow edits to original entities. |
| Run -> host lifecycle | Output-layer normalization and Undo must remain scoped to this operation; preserve CLAYER and the user's live drawing. |

## STRIDE Threat Register

| Threat ID | Category | Component | Severity | Disposition | Mitigation Plan |
|-----------|----------|-----------|----------|-------------|-----------------|
| T-261103-qkf-01 | Tampering | tb-trace-run / tb-path-poly | high | mitigate | Task 1 reuses read-only source collection, exact destination/ACI, owned-group readiness/closure and real-change rollback tracking; no source setters/deletion or CLAYER changes. Check source readback and require honest desktop Undo UAT status. |
| T-261103-qkf-02 | Tampering | gui-op / layer lists / snapshot | medium | mitigate | Task 2 retains literal callback tuples, common/multi and operation allowlists, existing data-only snapshot validation and captured-zone filters; test independent multi-layer lists and persistence. |
| T-261103-qkf-03 | Denial of service | tb-best / tb-walk | medium | mitigate | Task 1 changes angular subtraction only; preserve finite directed-edge cap, repeat detection, disconnected components and tolerances; run CW/CCW and gap regressions. |
| T-261103-qkf-SC | Tampering | Dependency installation | high | mitigate | No package installs are permitted; use installed Python stdlib, existing check helpers and native AutoCAD. |
</threat_model>

<source_audit>
| SOURCE | ID | Feature / constraint | Task | Status |
|--------|----|----------------------|------|--------|
| GOAL | quick request | Independent multi-layer Đường hoàn thiện in H566 Vẽ hình | 2 | COVERED |
| GOAL | quick request | CW from reverse incoming heading; retain left-to-right connected-source walk | 1 | COVERED |
| GOAL | quick request | Exact finish layer/red 1, existing low-line layer/green 3 | 1, 2 | COVERED |
| GOAL | ROADMAP Phase 1 | Preserve established source-connectivity, drawing safety and regression contract; do not claim unrelated old DWG UAT complete | 1, 2 | COVERED |
| REQ | LOW-01 | Existing low-line/riser behavior retained by actual tb-low-demo regression | 1 | COVERED |
| REQ | LOW-02 | No disconnected bridging; retain direct-edge proof and geometric tolerances | 1 | COVERED |
| REQ | SAFE-01 | Read sources; create only owned output; no source edits or DWG saves | 1, 2 | COVERED |
| REQ | SAFE-02 | CLAYER untouched; failure/cancel cleanup preserved | 1, 2 | COVERED |
| REQ | SAFE-03 | Own Undo group only; one-U acceptance; no rollback of an empty/foreign group | 1, 2 | COVERED |
| REQ | TEST-01 | One runnable native/source-contract check, honest automated versus desktop acceptance limits | 1, 2 | COVERED |
| RESEARCH | existing patterns | No task-specific RESEARCH artifact; discovery confirms existing engine, generic GUI registries, fixed-layer color helper, native checker pattern and missing pytest suite | 1, 2 | COVERED |
| CONTEXT | direct user constraints | No task CONTEXT artifact or D-NN IDs; preserve signatures, minimum correct shared diff, BOM/CRLF, no dependency/refactor expansion | 1, 2 | COVERED |
| CONTEXT | execution constraints | Graph first plus UNKNOWN text confirmation; sequential checkout; original STATE untouched; no commits/staging/branch/worktree or extra planning writes | 1, 2 | COVERED |
</source_audit>

<verification>
Run python -B scripts/check_finish_line.py --native as the single full feature check. Before implementation this file is absent; Task 1 creates it before production edits. Existing baseline commands are python -B scripts/check_drawing_inputs.py (9 offline checks passed during planning) and python -B scripts/check_legacy_source.py (offline portable-source check passed). Do not substitute the configured nonexistent pytest suite.

Record native process/log/result evidence and all unavailable/pending checks. Core Console math, native entity readback and source contracts do not prove DCL interaction, desktop COM TrueColor normalization, or full-operation Undo on a real drawing. Check final diff scope and unchanged STATE contents against the execution-start snapshot. The bare git diff --check intentionally checks only the uncommitted tree because staging/commits are forbidden; it is a whitespace check, not feature evidence. No git mutation is authorized.
</verification>

<success_criteria>
- H566 retains its single public command and existing loader manifest; the new field/action is reachable through the real Vẽ hình request/capture flow.
- Finish differs from low-line only in its independent input, CW sweep, user-facing identity and exact red destination; all connectivity and geometric safeguards remain shared.
- One new regression entry point covers CW versus CCW, reverse 180-degree origin, left/right bounds, disconnected rejection, direct-edge proof, existing low-line cases, GUI wiring, red/green contracts, source preservation and BOM/CRLF.
- Source-contract/native results are stated as actually run; unsafe or unavailable desktop GUI/ActiveX/Undo UAT stays explicitly pending.
- Only the listed runtime files/checker are edited during execution; the user's STATE change and unrelated files remain untouched, with no staging or commits.
</success_criteria>

<output>
Return changed files, actual checks and evidence limits, graph UNKNOWN/high-risk warnings and confirmed caller paths, and any pending safe-desktop UAT to the coordinator. Do not create extra planning reports or modify .planning/STATE.md.
</output>
