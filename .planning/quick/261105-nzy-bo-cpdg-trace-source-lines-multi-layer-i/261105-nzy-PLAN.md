---
phase: quick-261105-nzy
plan: "01"
type: execute
wave: 1
depends_on: []
files_modified:
  - src/functions/dap-trace.lsp
  - src/actions/boundary.lsp
  - src/inputs/keys.lsp
  - src/screens/pld.lsp
  - src/hoang_566.dcl
  - scripts/check_cpdg_trace.py
  - scripts/check_drawing_inputs.py
autonomous: true
requirements: [SAFE-01, SAFE-02, SAFE-03, TEST-01]
tracer_mode: false
estimate:
  tokens: 30000
  raw_tokens: 30000
  tasks: 3
  confidence: low
must_haves:
  truths:
    - "H566 / Vẽ hình offers an independent Bo CPDG multi-layer list with count, add/remove/clear, cancellation and existing settings persistence."
    - "Bo CPDG traces only admitted source edges and creates at most one largest valid bounded face per registered station; an exterior/union outline is not a competing face."
    - "CPDG does not require K98/U seeds, Bo K95, natural ground, current guide samples or Text TK samples. Registered station ownership and the positive station-scope radius remain required."
    - "Open gaps, unsupported geometry or uncertain ownership cannot produce a fabricated closing edge, enlarged tolerance or fallback BOUNDARY operation."
    - "New CPDG contours retain the existing CPDG output-layer family and ACI 4, pass owned-tail/space/plane/vertex readback, and do not modify sources or pre-existing outputs."
    - "Current layer and the existing owned-Undo contract survive success, refusal and error; K95, K98 and existing/finish-line behavior are not redefined."
    - "A repository-local runner executes production AutoLISP in a separate isolated Core Console; static, fixture-adapted native and pending desktop/Undo evidence are reported separately."
  artifacts:
    - path: src/functions/dap-trace.lsp
      provides: "CPDG-only bounded-face selection and job construction, reusing exact-source DAP noding and verified contour publication"
      contains: "cp-cpdg-trace-jobs"
    - path: src/actions/boundary.lsp
      provides: "CPDG-specific source/job dispatch inside the existing guarded lifecycle; K98 native boundary and K95 trace dispatch remain available"
      contains: "cp-cpdg-trace-jobs"
    - path: src/inputs/keys.lsp
      provides: "Bo CPDG in both common and multi-layer registries"
      contains: "Bo CPDG"
    - path: src/screens/pld.lsp
      provides: "Literal f_bocpdg callback and count fill through the existing layer-list dialog"
      contains: "f_bocpdg"
    - path: src/hoang_566.dcl
      provides: "Named Bo CPDG input without another public command"
      contains: "f_bocpdg"
    - path: scripts/check_cpdg_trace.py
      provides: "Offline contracts plus opt-in isolated native geometry, publication and sibling regressions"
  key_links:
    - from: src/screens/pld.lsp
      to: src/inputs/keys.lsp
      via: "f_bocpdg posts (pld, Bo CPDG, layers); existing gui-lay-loop authorizes gui-multi-keys"
      pattern: "Bo CPDG"
    - from: src/inputs/keys.lsp
      to: src/screens/snapshot.lsp
      via: "Unchanged gui-snap-save, gui-snap-ok and gui-snap-load enumerate gui-common-keys"
      pattern: "gui-common-keys"
    - from: src/actions/boundary.lsp
      to: src/functions/dap-trace.lsp
      via: "CPDG dispatch passes admitted records, Bo CPDG layers and existing station rows to cp-cpdg-trace-jobs, then uses verified trace publication"
      pattern: "cp-cpdg-trace-jobs"
    - from: src/functions/dap-trace.lsp
      to: src/functions/dap-topology.lsp
      via: "Reuse cp-dap-trace-next, area and simple-p; do not change K95 walk/pick semantics"
      pattern: "cp-dap-trace-next"
---

<objective>
Replace seed-driven Bo CPDG with source-edge tracing and expose the independent Bo CPDG multi-layer input. Select the largest valid bounded source face in each existing station scope, not the first anchored K95 ring or an outside perimeter.

Purpose: deliver the requested geometry without guessed gap closures or unrelated seed prerequisites.
Output: five focused runtime-file changes and two regression-checker files; no loader/manifest change, new dependency or public command.

Tracer opt-out for this quick plan: TRACER_MODE=false. The APPLOAD → H566 request → captured selection → cp-bo-run → owned publication architecture already exists and its loader/callback and isolated-native checks are proven. Keep that architecture; prove the new face-selection constraint in Task 1 rather than creating an artificial partial GUI mode. Three sequential tasks, one plan, no parallel edits.
</objective>

<execution_context>
Use the already-invoked GSD quick workflow. This plan authorizes implementation and isolated checks only. Do not stage, commit, push, switch branches, create a worktree, change instructions/configuration, or touch screenshots/8.png. Do not work on earlier pending UAT/fixes. All commands below run from the repository root.
</execution_context>

<context>
@.planning/STATE.md
@CLAUDE.md
@.claude/CLAUDE.md
@src/actions/boundary.lsp
@src/functions/dap-trace.lsp
@src/functions/dap-topology.lsp
@src/functions/dap-jobs.lsp
@src/functions/boundary-records.lsp
@src/functions/k98-layers.lsp
@src/functions/station-roles.lsp
@src/inputs/keys.lsp
@src/screens/pld.lsp
@src/screens/snapshot.lsp
@src/screens/layers.lsp
@src/inputs/layers.lsp
@src/inputs/region.lsp
@src/hoang_566.dcl
@src/utils/entities.lsp
@scripts/check_k98_ground.py
@scripts/check_k98_lifts.ps1
@scripts/check_k95_anchor.ps1
@scripts/check_k98_k95.ps1
@scripts/check_drawing_inputs.py
</context>

## Scope and decision handles

These handles transcribe the supplied quick-task request; there is no task-local CONTEXT.md or RESEARCH.md. They are not additional user decisions.

- D-01: Bo CPDG follows real source lines, like the existing source-tracing capability, instead of constructing from a seed with BOUNDARY.
- D-02: Add a multi-layer GUI input named exactly `Bo CPDG`.
- D-03: Choose the largest valid closed region per existing cross-section/station scope. Interpret region as a bounded face of the admitted planar source graph, not its exterior/union cycle.
- D-04: No imaginary closing edges, blind tolerance increases, source edits/deletions or DWG saves; preserve current layer and owned Undo.
- D-05: Preserve H566, APPLOAD/manifest and single UTF-8 BOM + CRLF in modified LSP/DCL.
- D-06: Focused CPDG change only; K95/K98 and earlier changes stay intact. No Git mutations or interaction with a live AutoCAD session.

<assumption_delta_decision>
Primary noun: the explicitly selected Bo CPDG source-layer list, stored as the existing label-to-comma-list identity. Decision: promote. It replaces CPDG's implicit K98/U geometry input; it is not an extra list alongside a still-required U seed. The common/multi registries already support plural values and existing snapshot validation; do not introduce a second settings store or schema version.
</assumption_delta_decision>

## Grounded implementation boundaries

- Current UI path: `src/screens/pld.lsp:3-27,33-81` → `src/screens/main.lsp:136-194` → `h566-op-cpdg` → `cp-bo-run` in `src/actions/boundary.lsp:31-483,486-488`.
- Shared field path already works: `src/screens/layers.lsp:51-102`, `src/inputs/layers.lsp:90-163`, and `src/screens/snapshot.lsp:38-207`. Registering the exact new key covers list editing, shape validation and persistence; these files need no production edits.
- Scope path: `gui-op` captures `*GUI-ZONE*` once; `bc-gather` in `src/functions/bocat-records.lsp:83-125` filters that same set and returns `(items all)`. Use `cadr`, not the frame-filtered `car`. Existing circle admission and nearest-station ownership are `cp-k98-only-in-circles` and `cp-k98-buckets`.
- Current CPDG jobs are U classifications/seeds (`src/functions/k98-layers.lsp:175-203`), followed by cell/pocket/zoom/BOUNDARY. Remove this dependency from the CPDG branch, not from shared K98 helpers.
- Reuse `cp-dap-trace-collect`/`node` and atom provenance (`src/functions/dap-trace.lsp:1-118`), `cp-dap-trace-next`, `area`, `simple-p` (`src/functions/dap-topology.lsp:9-79`), ring equality and owned writer (`src/functions/dap-trace.lsp:194-273`).
- Do NOT reuse `cp-dap-trace-jobs` or `cp-dap-trace-pick` as the CPDG selector. K95 chooses the first clockwise ring from first-layer anchors, not the largest face; its walk can deliberately fabricate a final-to-first segment at degree 1 (`src/functions/dap-topology.lsp:18-50`). K95's exception must remain K95-only.
- The existing writer hardcodes ACI 3 and the rerun check hardcodes `566_LOPDAP`. Generalize only those material parameters using `cp-mat-aci` and `car job`, keeping the existing job tuple and ownership/readback contract. K95 still supplies its original layer and therefore still receives ACI 3.

### CPDG prerequisites after the change

| Input/state | CPDG | Reason |
|---|---|---|
| Bo CPDG source layers | Required | Explicit geometry authority; never fall back to K98/Bo K95/all layers |
| Registered station rows and selected Lý trình layer identity | Required | Existing section ownership; use persisted registration, not new sample discovery |
| Positive finite `*CPDG-RAD*` | Required | Existing circle admission and nearest-station bucketing, not seed generation or gap tolerance |
| K98 layer list, U population, U midpoint/seed | Not required | Replaced by source faces |
| Bo K95, natural ground, existing/finish-line fields | Not required | Other operations' independent inputs |
| Live Dóng TK/Text TK samples, current X-calibration picks | Not required | Registered rows already retain calibrated axis/space identity |

Discretion, made explicit: preserve the existing CPDG result-layer family/ACI rather than inventing another output layer. For the single selected face, use its real X extent and the registered calibrated axis: zero `cp-k98-gap` maps to `566_CPDG_TC`, positive gap maps to `566_CPDG_LDXKC`. This is CPDG-only face placement, not a call to or modification of `cp-k98-class`, and not a claim that the legacy multi-U population was classified. The selection is one face per station, not one face per role. Missing/ambiguous station axis refuses. Do not derive a role from layer order, source color, the first source entity or a remembered sample.

## Pre-edit impact gate

Repository/worktree: `autolisp`, this checkout. Planner graph status: index `f12c86b`, HEAD `8a103bc`, one commit behind; AutoLISP symbol queries/context are missing and symbol/file impacts report **UNKNOWN**, with no resolved affected processes. This is unresolved graph coverage, NOT low risk or evidence of no callers. Do not refresh the index during this task if it would modify files outside the authorized set.

Before changing each existing function, repeat upstream impact using `node .gitnexus/run.cjs impact <symbol> --direction upstream --repo autolisp`. Warn before any HIGH/CRITICAL edit. For UNKNOWN/not-found, confirm every caller/reference with the text-search tool, including quoted calls/callback strings and test fixtures. Record UNKNOWN plus the text-confirmed blast radius; never label the graph clean.

Text-confirmed current callers to preserve:

| Existing function(s) | Callers/consumers |
|---|---|
| `cp-bo-run` | Three wrappers `h566-op-cpdg`, `h566-op-bok98`, `h566-op-bolopdap`; GUI dispatch in `src/screens/pld.lsp` |
| `cp-dap-trace-make`, `cp-dap-trace-taken` | Existing K95 branch of `cp-bo-run`; the new CPDG branch will be an additional consumer |
| `cp-dap-trace-jobs` (reuse context, do not change) | `cp-bo-run` and `kb-k95-rings` in `src/functions/k98-side.lsp:594-625`; the latter supplies K98 bottom clipping |
| `cp-dap-trace-pick`/`walk` (do not change) | DAP bucket-job/pick chain and K95 native fixture; generated-closure behavior is tested explicitly |
| `gui-common-keys` | Field pick/bind in inputs/layers and save/validate/load in snapshot |
| `gui-multi-keys` | Field pick, station display and gui-lay-loop whitelist |
| `gui-actions`, `gui-fill` | `gui-show`; callback/source/native checkers also inspect these |

New CPDG helpers have no prior callers; confirm name absence before defining them. No symbol renames or shared-classifier changes.

<tasks>

<task type="auto" tdd="true">
  <name>Task 1: Replace CPDG seed construction with station-local bounded-face tracing</name>
  <files>src/functions/dap-trace.lsp, src/actions/boundary.lsp, scripts/check_cpdg_trace.py</files>
  <read_first>Read the existing noding/provenance, K95 walker/selector, trace writer, cp-bo-run branch points, cp-k98-buckets and cp-mat-aci named above. Inspect scripts/check_k98_ground.py for safe isolated launch and scripts/check_k98_lifts.ps1 for fixture-only adapter isolation. Do not execute the desktop-attaching scripts.</read_first>
  <behavior>
    - A real closed rectangle from two admitted source layers produces one source-backed clockwise job and one closed CPDG LWPOLYLINE with ACI 4; no U input is configured.
    - A 10 by 4 rectangle divided at X=2 produces bounded faces of area 8 and 32; select 32, never the area-40 outside/union perimeter. Both directions of a simple loop do not count as two competing faces.
    - Two disconnected source loops in the same station compete by actual area; select one largest loop, independent of source direction, source enumeration or Bo CPDG layer-list order.
    - An open chain or a nonzero closing gap returns no CPDG job, even when the existing K95 walk could generate an endpoint closure. Every closing segment has source provenance.
    - CPDG station bucketing and output layer choice work with K98, ground, Bo K95 and live guide/TK samples absent; the existing registered station/radius scope is still enforced.
  </behavior>
  <action>
Implement D-01, D-03, D-04 and D-06. Start by creating scripts/check_cpdg_trace.py with offline and --native --core-only modes and a failing native production-LISP fixture for the happy path, divided rectangle and open-gap refusal. Fail on wrong geometry/assertions, not on a malformed fixture or missing load. No package installation or Python geometry port.

In src/functions/dap-trace.lsp add CPDG-prefixed helpers, using plain lists: cp-cpdg-trace-prune for a read-only working edge list, cp-cpdg-trace-face/faces for directed face traversal, cp-cpdg-trace-largest for selection, cp-cpdg-trace-source-p for closing-edge/provenance validation, and cp-cpdg-trace-jobs with signature (recs lays cens rad rows). Keep helpers together in this already-loaded module; no module/manifest additions. Reuse DAP's real entity reader, noding and source atoms. Select only explicitly configured, visible source layers, excluding the same generated material/registration layers that the DAP collector excludes. Preserve the existing exact contacts/coordinate-scaled roundoff bound; numeric uncertainty or unsupported curved/fitted/noncoplanar geometry names a refusal rather than dropping a competing wall.

Enumerate faces on the noded planar graph, not arbitrary graph cycles: use both directed half-edges of every atom and the existing next-ray angular rule. Close only upon returning to the starting directed half-edge; track directed visits with a bound of twice the atom count. Never stop merely because an intermediate vertex repeats. For CPDG traversal only, iteratively remove degree-one edges from a working graph to exclude acyclic tails; do not edit sources, remove dividers, or change the K95 walk. No endpoint-to-start synthetic segment is permitted. Reject zero-area, non-simple/self-touching candidates. With the existing next-ray convention, clockwise negative-area simple faces are bounded candidates and the positive-area exterior walk is excluded BEFORE comparing absolute areas. Retain real noded vertices/atoms for output proof; use normalized rings only for equality/tie ordering. Reject a hole-bearing/multi-boundary station that cannot be represented by one valid simple contour rather than publishing the containing walk as filled area. Choose maximum actual bounded-face area across all components of the station; exact equal areas use a canonical normalized-vertex lexicographic tie-break, not layer/entity insertion order or a sort that discards equal entries.

Build buckets with existing circle admission/nearest-station ownership. Validate the station marker space and one supported XY plane before collecting its graph. A bucket yields zero or one job in the unchanged seven-field trace shape: (output-layer points anchor-record owner-centre used-real-atoms elevation nil). Choose a real used-atom provenance record as anchor. Apply the explicit CPDG-only calibrated-axis layer convention above. Localize DAP/K98 helper diagnostics while computing CPDG and propagate a named CPDG refusal; a subsequent station or sibling operation must not clear a prior ownership conflict. An ambiguous station assignment refuses before publication. An ordinary station with no valid closed face is reported and skipped, without changing another station's chosen face.

In cp-bo-run, select Bo CPDG layers for CPDG (including its existing non-GUI layer-pick path), Bo K95 for DAP and the existing K98 list for K98. Keep station/radius validation for its actual ownership purpose. CPDG must not call cp-role-items, cp-k98-jobs, cp-u-pt, cell/pocket/seed generation or native boundary/zoom construction. Use the already-gathered full records, new CPDG jobs, pre-run output snapshot and ownership buckets. Route CPDG through the existing trace publication loop; native cell/pocket/BOUNDARY remains K98-only. Keep K95 source/job behavior, clocks and output family unchanged. Adjust CPDG no-jobs/refusal messages to name Bo CPDG/closed regions rather than object U.

Generalize cp-dap-trace-taken's layer comparison to car job, retaining same station, drawing space, plane and normalized actual-ring checks. Generalize cp-dap-trace-make's entity ACI and readback ACI to cp-mat-aci of the job layer. For CPDG layers additionally require nil generated-closure metadata and real source proof for every consecutive/closing edge. Keep K95's original endpoint exception, clockwise/plane/space/readback checks, exact appended-tail ownership, cleanup and 1/0/-1 result contract. A cleanup/ownership uncertainty stops subsequent jobs. Preserve cp-undo-ready/cp-undo-close and all normal/error restores; do not introduce a second transaction wrapper.

The native runner must discover the installed Core Console and create one fresh temporary directory/profile, load the real entry with checkout-relative root resolution, require the load flag, and execute production AutoLISP. Follow the existing /isolate, no input-DWG launch pattern, use a sub-60-second timeout and kill only the process it starts. For Core Console's absent ActiveX, isolate any necessary fixture metadata/bbox/liveness/owner adapters inside this child process only; never alter production adapters or substitute the face algorithm, writer, noding or acceptance logic. Exercise real scratch entmake/entget publication with those explicitly declared fixture adapters. Return nonzero failure for wrong results; exit 2/PENDING for unavailable native runtime or an unexecuted required lane. Retain logs/results in its new temporary directory and label adapter-limited evidence accurately.
  </action>
  <verify>
    <automated>python -I -X utf8 scripts/check_cpdg_trace.py --native --core-only</automated>
    <human-check>Desktop one-U/COM acceptance is not established by fixture adapters. Keep it pending until an authorized disposable-drawing check; do not attach to the open desktop.</human-check>
  </verify>
  <done>The native core lane proves a largest bounded face, rejection of the exterior and open gaps, and actual owned CPDG entity readback. CPDG no longer depends on U/K98 seed inputs; K95 keeps its original selector and endpoint behavior. Missing native execution is reported as PENDING, never replaced by an offline PASS.</done>
</task>

<task type="auto" tdd="true">
  <name>Task 2: Expose Bo CPDG through the existing multi-layer input and settings path</name>
  <files>src/inputs/keys.lsp, src/screens/pld.lsp, src/hoang_566.dcl, scripts/check_cpdg_trace.py</files>
  <behavior>
    - f_bocpdg posts exactly (pld, Bo CPDG, layers); op_cpdg still routes through H566 to the existing operation wrapper.
    - Adding A,B,a stores two actual layer identities, displays 2 and does not replace K98 or Bo K95; reorder does not change CPDG's largest-face result.
    - Save/load and explicit clear round-trip through H566_GUI_SETTINGS_V1. A valid older snapshot without Bo CPDG clears a stale live value; malformed/duplicate key payloads are refused as data.
    - Existing layer-dialog cancellation and persistence-write rollback retain the accepted list; clearing Bo CPDG changes no calibration or other input.
  </behavior>
  <action>
Implement D-02 and D-05. First extend the new runner with failing registry/callback/snapshot tests. Add exactly Bo CPDG to gui-common-keys and gui-multi-keys, not gui-text-keys. Add one f_bocpdg list_box row beside Bo K95 in kcs_gui, matching its count/list affordance, with visible label Bo CPDG. Bind its literal layers request in gui-actions and fill its count with gui-lay-count-fill in gui-fill. Retain the op_cpdg button and dispatch unchanged.

Use existing gui-lay-loop, gui-lay-add-live, gui-clear-field, gui-lay-count and common-key snapshot enumeration. No per-feature list editor, runtime globals, settings schema bump or special snapshot branch is needed: validation already accepts common-key layer lists, and load replaces the whole validated layer alist. Test both independent CPDG/K95 values and omission/clear behavior instead of editing snapshot just to mention the new key. Keep natural ground single-layer and every existing callback intact. Use ASCII-safe AutoLISP string literals consistent with current source, and preserve exactly one BOM and CRLF in all three modified LSP/DCL files.

In native fixtures record/evaluate the actual callback strings as existing checkers do; stub only DCL endpoints. Exercise the real layer-list/save/validate/load/clear functions in the isolated profile, including a failed store write and cancellation transaction where the fixture can inject that boundary. Do not claim this opens real DCL. Connect the tested Bo CPDG stored value to the new CPDG job path so the tests cannot pass with an unused field.
  </action>
  <verify>
    <automated>python -I -X utf8 scripts/check_cpdg_trace.py --native</automated>
    <human-check>On a later authorized drawing copy, H566 / Vẽ hình must show Bo CPDG, open its list on the count, retain add/remove/clear behavior and run the original bo cpdg button without a seed prompt.</human-check>
  </verify>
  <done>The new visible multi-layer field reaches the source tracer and existing persistence path; other fields/calibration remain independent. Encoding and callback tests pass; actual dialog interaction is explicitly distinct from native callback evaluation.</done>
</task>

<task type="auto" tdd="true">
  <name>Task 3: Pin source topology, safety and non-CPDG regressions</name>
  <files>scripts/check_cpdg_trace.py, scripts/check_drawing_inputs.py, src/functions/dap-trace.lsp, src/actions/boundary.lsp</files>
  <behavior>
    - Split/reversed/overlapping duplicate edges, real T/cross contacts, and a closed face with a dangling tail retain source-backed results. A nonzero sub-tolerance gap remains open.
    - Adjacent divided faces never become their larger union; disjoint loops choose the largest once, exact ties are deterministic, and large coordinate translations preserve the choice.
    - No-loop, collinear/zero-area, unsupported/bulged geometry, wrong plane/space and ambiguous nearest-station cases cannot publish a guessed contour.
    - Two stations choose independently; off-zone and generated results cannot become source walls; rerun suppresses the same actual ring without deleting or rewriting old output.
    - Native K95 anchor tests retain first-source-closed precedence AND the existing endpoint-only exception; K98/K95 clipping and H3 lifting controls remain unchanged.
  </behavior>
  <action>
Complete D-03 through D-06 by expanding the same runner, not a new test framework. Add the cases in behavior plus nested closed components to prove a containing boundary is not silently advertised as a simple hole-free face. Verify every produced point sequence against real atom provenance, not only its area/bbox. Add an unselected much larger loop as an admission control and a two-station case proving selection is not drawing-global. Test both CPDG output layers under the documented axis rule, ACI 4 versus unchanged DAP ACI 3, exact same-ring rerun recognition, and source DXF/current-layer preservation around successful and failed publication. Exercise rejection/readback cleanup and refusal of a foreign-open Undo group without closing it; record production COM/one-U integration as pending if the isolated host cannot execute it.

For K95 and K98/K95 native controls, reuse the existing AutoLISP $body/$locals fixture text from scripts/check_k95_anchor.ps1 and scripts/check_k98_k95.ps1 inside the new isolated runner, following the already-proven extraction pattern. Parse those known assignments, assert extraction succeeds and load their actual listed production modules. Never execute their PowerShell wrappers: both call GetActiveObject/SendCommand against the live desktop. Run their exact PASS expectations, including K95's deliberately generated endpoint case, in the isolated process only. This prevents a global no-generated-edge change from breaking K95 or its K98 fill consumer. Also run the existing safe isolated H3 checker separately.

Extend scripts/check_drawing_inputs.py to cover f_bocpdg and both key registries. Update only superseded CPDG dispatch assertions: K98 still retains its existing seed/pocket/native boundary path, while CPDG has explicit face dispatch and no native boundary fallback. Do not weaken checks for existing helpers, K95 anchoring, source format, current layer/owned Undo, manifest or sole public command. Scope assertions to actual functions/branches rather than comment text or a file-wide ban on a native function still used by K98. Fix only defects exposed in the two authorized runtime files; a need to change another production subsystem must be surfaced, not broadened silently.

Use the verification commands below. The new runner's default mode is offline contracts; --native adds actual AutoLISP lanes and never treats an absent result as PASS. Native sibling fixture results must be individually named, not hidden behind one successful core test. Do not use the configured nonexistent pytest suite. scripts/check_finish_line.py cannot currently import sibling helpers under -I; use its tested ordinary-Python command, not an unrelated import-path edit. Preserve all unrelated source and screenshot bytes. Report implemented checks and pending desktop acceptance directly to the orchestrator; do not stage/commit or create extra reports.
  </action>
  <verify>
    <automated>python -I -X utf8 scripts/check_cpdg_trace.py --native &amp;&amp; python -I -X utf8 scripts/check_drawing_inputs.py &amp;&amp; python -I -X utf8 scripts/check_legacy_source.py &amp;&amp; python -I -X utf8 scripts/check_k98_ground.py &amp;&amp; python -X utf8 scripts/check_finish_line.py</automated>
    <automated>powershell.exe -NoProfile -NonInteractive -File scripts/check_k98_lifts.ps1</automated>
    <human-check>Only after explicit authorization, use a disposable copy of the screenshot's drawing: choose Bo CPDG layers, run H566 over multiple registered sections, inspect the largest actual region per section, rerun, cancel/refuse an open gap, confirm source/current layer unchanged and undo the entire operation with one U. Also smoke Bo K95 and Bo K98 on appropriate existing fixtures. Until then real DCL, production ActiveX and one-U drawing acceptance remain pending.</human-check>
  </verify>
  <done>All requested native topology cases and isolated K95/K98 sibling controls have named results; offline checks pass without weakening their retained contracts. No live drawing was contacted and no Git mutation occurred. Final evidence distinguishes offline PASS, native fixture-adapted PASS, native PENDING and unperformed desktop/Undo UAT.</done>
</task>

</tasks>

<threat_model>
## Trust Boundaries

| Boundary | Description |
|---|---|
| DCL/settings → admitted source layers | Layer names/count displays and saved lists are data, never executable instructions or permission to scan arbitrary sources |
| Captured selection/station registration → geometry graph | Only admitted real same-space/plane source records may become walls; ownership ambiguity is not a free station |
| Candidate/job → drawing mutation and cleanup | Only proven closed source faces may be published; source and existing entities must not be mistaken for owned output |
| Regression runner → AutoCAD host | Tests may control only a newly launched isolated child, never an existing document/session |

## STRIDE Threat Register

ASVS level 1; blocking threshold high. All high threats below must be mitigated before claiming completion.

| Threat ID | Category | Component | Severity | Disposition | Mitigation Plan |
|---|---|---|---|---|---|
| T-261105-nzy-01 | Tampering | cp-cpdg-trace-faces/jobs | high | mitigate | Exact-source noding/provenance, half-edge bounded-face orientation, no generated closure/tolerance change; native divided-region and sub-tolerance-gap assertions |
| T-261105-nzy-02 | Spoofing | Source/station ownership | high | mitigate | Preserve captured-zone, visible explicit layer, generated-layer exclusion, registered space/plane and nearest-circle ambiguity gates; two-station/off-zone fixtures |
| T-261105-nzy-03 | Tampering | cp-dap-trace-make and cp-bo-run | high | mitigate | Preserve exact appended-tail ownership, native readback, cleanup only of proven new output, stop on -1 and owned Undo/current-layer restores; test failure paths and keep desktop Undo evidence pending |
| T-261105-nzy-04 | Tampering | scripts/check_cpdg_trace.py | high | mitigate | Fresh isolated Core Console/profile, no input DWG or live COM attachment, no trust-setting changes, timeout targets only its child; never execute existing desktop wrappers |
| T-261105-nzy-05 | Tampering | GUI snapshot/list input | medium | mitigate | Existing common-key data validation, literal callbacks, no evaluation of stored layer values; malformed/duplicate/clear/rollback tests |
| T-261105-nzy-06 | Denial of Service | Station-local noding/face traversal | medium | mitigate | Reuse station-local pairwise noding, finite directed-edge traversal bound and existing job cap; do not widen to a drawing-global graph |
| T-261105-nzy-07 | Repudiation | Verification claims | medium | mitigate | Distinct offline/native-adapted/PENDING/desktop evidence; missing native result is nonzero, no claimed one-U acceptance from a shim |
| T-261105-nzy-SC | Tampering | Dependency installation | high | mitigate | No npm/pip/cargo installs or new packages are authorized; reuse installed Python stdlib and native AutoCAD only |
</threat_model>

## Multi-source coverage audit

| Source | Item | Coverage |
|---|---|---|
| GOAL | Supplied quick-task CPDG source tracing, multi-layer input and largest region | Tasks 1–3; source request supersedes stale lowline-only scope for this focused task |
| GOAL | ROADMAP lowline repair itself | Other phase/earlier tasks; not implemented or claimed complete here |
| REQ | SAFE-01, SAFE-02, SAFE-03 | Tasks 1/3 preserve source, current layer and owned Undo; desktop proof explicitly pending authorization |
| REQ | TEST-01 verification discipline | Native/offline runner in Tasks 1–3, sibling controls and separate desktop acceptance |
| REQ | Inline CPDG request | All requested behaviors covered by Tasks 1–3; no phase requirement IDs were supplied for this new feature |
| RESEARCH | No task-local RESEARCH.md; fresh code/native discovery | Existing atom/noding reuse, first-ring/generated-edge incompatibility, hardcoded writer material, shared K98 consumers and isolated launch limitations addressed above |
| CONTEXT | D-01/D-03 | Task 1 plus topology expansion in Task 3 |
| CONTEXT | D-02 | Task 2 and regression wiring in Task 3 |
| CONTEXT | D-04/D-05/D-06 | All tasks, safety model and verification boundaries |

No deferred ideas are implemented. Existing pending H3/H5/lowline UAT is not authority to touch their fixes.

<verification>
Baseline established during planning: existing drawing-input checks PASS (9 source-contract checks), portable-source checks PASS, natural-ground offline checks PASS, finish-line offline checks PASS. The existing isolated adapter ran the unmodified K95 anchor and K98/K95 fixture bodies: both PASS. The safe natural-ground --native runner executed production kb-ground-demo: PASS. These are not CPDG implementation evidence.

The plan introduces scripts/check_cpdg_trace.py; it does not exist at baseline. Its CPDG assertions must first expose the missing/new behavior, then pass on production AutoLISP. Existing check_finish_line.py under -I fails with a sibling-import error; the ordinary command above passed and is intentionally preserved.

Require the new named native cases, existing offline commands and isolated H3 regression. Review the diff for exactly the seven authorized files and LSP/DCL encoding invariants. Graph UNKNOWN remains a limitation, backed by renewed text caller confirmation, not an all-clear. No commit is authorized, so no commit-time graph mutation/checkpoint is scheduled.
</verification>

<success_criteria>
- Bo CPDG is usable through the original H566 GUI and existing settings/list workflow.
- CPDG selects one maximum valid bounded source face per eligible station, never an exterior/union perimeter, unproven endpoint chord or global drawing winner.
- No K98/U/ground/K95 seed prerequisite survives in CPDG; station/radius requirements remain justified by existing ownership scope.
- K95 first-anchor/endpoint behavior and K98 native boundary/classification/clipping contracts remain intact; CPDG uses the retained output family and documented face-axis placement rule.
- The new runner is reproducible from the checkout and executes real AutoLISP without touching a live drawing. Native inability is PENDING, not a static substitute.
- Sources, old results, public command, loader manifest, current-layer/owned-Undo guards and source encoding are preserved. Actual drawing/UI/one-U acceptance is claimed only after authorized desktop verification.
- No Git mutation, unrelated fix, instruction/configuration change or screenshot modification occurs.
</success_criteria>

<output>
Return execution results and exact test outcomes to the quick-task orchestrator. Do not stage or commit. Do not create additional report/summary artifacts or edit STATE.md/ROADMAP.md from this plan; the orchestrator owns any authorized bookkeeping. Keep temporary native evidence isolated and identify pending desktop UAT explicitly.
</output>
