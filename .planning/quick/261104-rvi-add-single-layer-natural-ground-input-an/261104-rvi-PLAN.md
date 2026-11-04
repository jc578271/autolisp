---
phase: quick-261104-rvi
plan: "01"
type: execute
wave: 1
depends_on: []
files_modified:
  - src/hoang_566.dcl
  - src/screens/pld.lsp
  - src/screens/main.lsp
  - src/inputs/layers.lsp
  - src/screens/snapshot.lsp
  - src/functions/k98-side.lsp
  - src/actions/bienk98.lsp
  - scripts/check_k98_ground.py
autonomous: true
requirements: [SAFE-01, SAFE-02, SAFE-03, TEST-01]
estimate:
  tokens: 52000
  raw_tokens: 52000
  tasks: 3
  confidence: low
must_haves:
  truths:
    - "H566 > Vẽ hình shows Đường tự nhiên as one replaceable layer, not a multilayer list; accepted picks, clear and saved settings use its existing canonical key."
    - "For each already-classified outward K98 side, only an original upper endpoint strictly below unambiguous natural ground at that endpoint's X admits a copy and EXTEND. Above and equal endpoints create no copy."
    - "Missing, unsupported or ambiguous local ground refuses the affected side with a diagnostic; another eligible side remains eligible. No extrapolation, nearest-height selection or widened tolerance supplies ground."
    - "The natural-ground condition affects sides mode only; bottom-mode K95 clipping, source geometry, current layer, output ownership/readback and the operation's own Undo lifecycle remain intact."
    - "Verification separates offline contracts, native AutoLISP fixtures in an isolated unsaved Core Console, and pending desktop DCL/EXTEND/Undo acceptance; it never attaches to a live AutoCAD session."
    - "No staging, commits, pushes, branch/worktree changes or ROADMAP edits occur; all implementation changes remain pending."
  artifacts:
    - path: src/hoang_566.dcl
      provides: "Natural-ground label, layer-name display, pick and field-clear controls on kcs_gui"
    - path: src/screens/pld.lsp
      provides: "Literal natural-ground callbacks and display through existing GUI requests"
    - path: src/screens/snapshot.lsp
      provides: "Single-layer natural-ground snapshot validation without a new schema or persistence store"
    - path: src/functions/k98-side.lsp
      provides: "Finite same-X ground comparison, validated ground reader, per-side gate and kb-ground-demo"
    - path: src/actions/bienk98.lsp
      provides: "Ground admission before adding each side spec; existing copy/EXTEND path unchanged"
    - path: scripts/check_k98_ground.py
      provides: "Offline source contracts and opt-in isolated native regression; no live automation"
  key_links:
    - from: src/screens/pld.lsp
      to: src/inputs/layers.lsp
      via: "gui-request pick -> c:H566 -> gui-field-bind -> existing gui-field-pick common-key branch -> gui-lay-put"
      pattern: "f_duongtunhien"
    - from: src/screens/snapshot.lsp
      to: src/actions/bienk98.lsp
      via: "H566_GUI_SETTINGS_V1 -> gui-snap-load -> gui-lay-get using the same natural-ground key"
      pattern: "gui-lay-get"
    - from: src/actions/bienk98.lsp
      to: src/functions/k98-side.lsp
      via: "kb-side-out -> kb-side-ground-check -> append approved spec only"
      pattern: "kb-side-ground-check"
    - from: src/screens/main.lsp
      to: src/inputs/layers.lsp
      via: "field-clear allowlist -> gui-clear-field with rollback on failed persistence"
      pattern: "gui-clear-field"
---

<objective>
Add the single-layer Đường tự nhiên input and condition the existing Mở rộng biên K98 operation independently for each outward side: extend only when the selected source side's original upper endpoint lies strictly below the natural-ground profile at the same X.

Purpose: Prevent side extension above/on natural ground without changing source classification, the native extension target, the bottom operation or drawing ownership.
Output: One small feature across existing GUI, persistence and K98 modules, with a runnable regression and explicit evidence limits.

The quick request is new authorized scope; the older milestone's statement that no K98 feature was requested does not override this request. Do not mark the original LOW-01/LOW-02 work complete or change ROADMAP.md.
</objective>

<execution_context>
This plan belongs to the already-started /gsd-quick workflow. Execute sequentially in the current checkout. The following restrictions override any workflow defaults, including atomic-commit instructions: DO NOT stage, commit, push, change branches, create worktrees or edit ROADMAP.md. Do not modify project instructions or workflow configuration. Leave code changes pending.

No live AutoCAD attachment, GetActiveObject, SendCommand, live drawing probes, cancellation, drawing creation/deletion in an existing session, or user-DWG open/save is authorized. Native tests may launch a separate Core Console with a fresh isolated profile and a new unsaved disposable drawing only. Never run scripts/check_k98_k95.ps1 or scripts/check_k95_anchor.ps1 directly: both attach to the active desktop drawing. Do not change SECURELOAD, TRUSTEDPATHS or other host trust settings.

Every changed LSP/DCL must retain UTF-8 with exactly one BOM, CRLF-only newlines, existing Vietnamese spelling and ASCII backslash-U-plus escape conventions in LSP literals. Preserve existing formatting; do not normalize whole files. No dependencies, packages, new public commands, loader changes or broad refactors.
</execution_context>

<context>
@CLAUDE.md
@.claude/CLAUDE.md
@.planning/STATE.md
@.planning/config.json
@src/hoang_566.dcl
@src/inputs/keys.lsp
@src/inputs/layers.lsp
@src/screens/pld.lsp
@src/screens/main.lsp
@src/screens/snapshot.lsp
@src/functions/k98-side.lsp
@src/actions/bienk98.lsp
@scripts/check_drawing_inputs.py
@scripts/check_finish_line.py
@scripts/check_k98_lifts.ps1

Live-source findings, not the stale codebase map:
- gui-common-keys already contains Đường tự nhiên; gui-multi-keys and gui-text-keys do not. The existing generic gui-field-pick branch consequently REPLACES its layer via gui-lay-put. Do not add it to gui-text-keys: that would send geometry through the TEXT/guide picker and calibration invalidation.
- gui-snap-save/load already enumerate gui-common-keys. No new key, store, schema version or loader entry is needed. gui-snap-ok currently gives this field the common multilayer validation; tighten that field alone.
- Actual operation: c:H566 -> gui-show -> gui-actions -> gui-request("pld", "morongbienk98", "op") -> gui-op -> gui-capture -> h566-op-morongbienk98 -> kb-extend-run("sides").
- kb-extend-run resolves persisted registrations using cp-reg-dongs, gathers K98 using bc-records, buckets with cp-k98-buckets, classifies with cp-k98-class, obtains kb-side-sign/kb-side-out, then creates tracked copies, calls native EXTEND and validates with kb-side-copy-check. h566-op-bienk98 calls the SAME function with "bottom"; guard all new ground work by sides mode.
- kb-side-out selects the real upward, floor-adjacent side, not the highest vertex of the entire source polyline. Use that spec's original upper point for this request.
- Existing finite interpolation is inline in cp-k98-bot and kb-floors, not a reusable arbitrary-ground function. cp-ray-at and cp-k98-cpdg-floor choose a first/nearest hit and cannot prove unique natural ground. Do not change or repurpose them.
- Reuse bc-records for the unchanged K98 gather, plus bc-lay-str, cp-window-ssget, gui-zone-has, cp-source-visible-p, cp-k98-buckets, cp-dap-point-p, cp-reg-same-space/ltq-space-of, kb-bottom-plane, tb-segs and existing polyline readers. A ground gather cannot blindly reuse bc-records: that helper silently omits bounding-box read failures, which could hide a competing ground source. Use a small strict collector with these existing selection/read primitives, not a new geometry subsystem.

<interfaces>
Existing contracts:
- Entity record: (ename minx miny maxx maxy), from bc-records. nil layer list returns no records, not all layers. GUI gathering respects the authoritative captured zone and visible sources.
- Registration row: (centre registration live-station calibrated-axis-X). Bucket: (centre axis-X source-record ...).
- kb-side-read(it): (segments layer plane-elevation handle), or nil with *CP-K98-WHY* for existing source-validation failure.
- kb-side-out(vs, side): ((layer plane-elevation) (floor-point upper-point) ((upper-point floor-point))). Its second point in the second element is the comparison point. Do not alter this payload.
- tb-segs returns native straight edges, refusing bulges/unsupported types; polyline XY coordinates are OCS-shaped. Confirm the positive WCS-XY normal and plane before using XY as WCS. DXF/COM Elevation is the Z plane, NOT cross-section height Y.
- cp-dap-point-p(point, centre, radius) checks the actual point against the station circle and captured GUI window. A source bounding-box hit alone is not ground evidence.

New internal contracts, all in k98-side.lsp:
- kb-ground-records(single-layer-list, centres, radius): ("ok" records) or ("err" reason). Records retain the existing (ename minx miny maxx maxy) shape. Gather exact chosen-layer entities once without discarding relevant unsupported types; unlocalizable selection/box-read failure refuses sides mode, not an incomplete list.
- kb-ground-y(x, segments, centre, radius, window): ("ok" y) for one finite, single-valued intersection inside the station circle and optional WCS window, otherwise ("err" reason). window is nil or the existing two-corner WCS box. Outside-domain hits are excluded before ambiguity counting; a vertical interval crossing the query domain is ambiguous. No entity or host mutation.
- kb-ground-read(record): ("ok" normalized-segments) for supported open straight LINE/LWPOLYLINE/2D POLYLINE in a provable WCS-XY plane, otherwise ("err" reason). Use existing readers and plane proof rather than a new geometry subsystem.
- kb-side-ground-check(spec, source-record, centre, radius, ground-records, registration-rows): ("ok" below-p ground-y) or ("err" reason). Normal above/equal returns ok with below-p nil; only ok with below-p T authorizes a spec. Ground-only refusals never mutate the caller's *CP-K98-WHY*.
- kb-ground-demo(): T on every assertion passing, nil plus named failure diagnostics otherwise. Explicit invocation only; no new load-time demo invocation.
</interfaces>
</context>

<impact_analysis>
Repository autolisp, current checkout/index f12c86b on fix/noi-net-thap; index content current. Concept queries and named-symbol context were run first. AutoLISP symbols were not resolved by this index. Upstream impact for kb-extend-run, gui-actions, gui-fill, c:H566, gui-clear-field, gui-snap-ok and gui-snap-save returned UNKNOWN/target-not-found. File impacts for bienk98.lsp and k98-side.lsp also returned UNKNOWN, with no resolved callers. These are unresolved graph results, NOT low-risk findings. No HIGH/CRITICAL graph verdict was returned.

Source confirmation after the empty graph results:
- kb-extend-run callers: h566-op-morongbienk98("sides") and h566-op-bienk98("bottom"); both reachable through gui-op. kb-side-out currently has one production caller, the sides spec loop.
- gui-actions/gui-fill callers: gui-show; c:H566 owns the dialog loop and is the public command.
- gui-clear-field callers: c:H566 and gui-lay-loop. Preserve station, multilayer and KL behavior.
- gui-snap-ok caller: gui-snap-load through vl-catch-all-apply. gui-snap-save callers include c:H566, gui-lay-loop, gui-clear-all, gui-clear-field, lt-gui-quad-run and tb-trace-run. Persisted-data changes therefore require the existing GUI/finish-line regressions.
- Indexed process results are Python source-check flows, including Main -> Form_at/Norm/Balanced/Load and Check_snapshot_retirement -> Norm; they do not map the AutoLISP GUI/K98 runtime. The earlier process enumeration was capped, so absence never proves a flow unaffected.

Before any function edit, rerun upstream impact for that function using the bound autolisp repository, then confirm unresolved callers by a targeted text search. Do not re-index. Record the graph limitation with execution results. Read-only git diff/status and graph detect-changes are allowed; they are not permission to commit.
</impact_analysis>

<dependency_graph>
One plan in wave 1; its tasks execute sequentially because the DCL/PLD/checker edits overlap. No worktree or parallel lane is needed.
| Task | Needs | Creates/enables |
|---|---|---|
| 1 | Existing common key, generic picker/snapshot, K98 side spec/action | Reachable persisted ground pick, end-to-end per-side admission, runnable tracer/demo |
| 2 | Task 1 field and checker | Independent clear through the existing dispatcher with rollback |
| 3 | Tasks 1-2 behavior | Strict persisted cardinality and full edge-case/preservation verification |
</dependency_graph>

<tasks>

Execution scope override (user-authorized Ponytail adjustment): keep all three runtime tasks and fail-closed validation; replace the full callback/persistence/action tracer and per-function fixture suite with one explicitly invoked kb-ground-demo plus one concise wiring/format checker and the existing drawing-input, legacy-source and finish-line regressions. Do not add fixed baseline hashes, dependencies or a framework. Isolated Core Console may run the demo only, with a fresh unsaved document/profile and 60-second timeout; report native failures/PENDING separately from offline PASS. Desktop UAT remains pending. No commits, STATE/ROADMAP/config/instruction edits or live-desktop access.

<task type="tracer" tdd="true">
  <name>Task 1: Select and persist one ground layer, then admit only a strictly-below side through the existing action</name>
  <files>src/hoang_566.dcl, src/screens/pld.lsp, src/functions/k98-side.lsp, src/actions/bienk98.lsp, scripts/check_k98_ground.py</files>
  <behavior>
    - A geometry pick for Đường tự nhiên replaces the previous single layer through existing gui-field-bind; cancel preserves the accepted value. Save/load round-trips the same key.
    - A horizontal ground at Y=10 admits a side with original upper Y=9; Y=10 or Y=11 admits nothing. The ground is tested at the original upper point's X, not at the floor, whole-profile maximum or future EXTEND endpoint.
    - Left below/right above and their mirrored case admit exactly one corresponding spec; neither a ground-only refusal nor a normal above/equal decision poisons the other side.
    - Missing layer/ground, a same-X vertical segment, multiple possible heights, unresolved geometry/ownership or absent finite coverage never authorize a copy.
  </behavior>
  <action>
First create scripts/check_k98_ground.py with a dependency-free offline mode and opt-in --native --tracer mode. Reuse load/form_text/balanced and source-format checks from check_drawing_inputs.py; follow check_finish_line.py's separate Core Console process pattern, not the live PowerShell runners. Make its imports work under python -I by explicitly adding only the repository scripts directory, as check_legacy_source.py does. Default mode must not start AutoCAD. Native mode discovers an installed Core Console, uses a fresh temp directory/profile, no input DWG and a bounded 60-second launch, loads this checkout's entry via *H566-LOAD-ROOT*, explicitly checks the result file and exits nonzero on failures. Exit 2 with PENDING for unavailable/unsupported native execution, never PASS. Keep temp evidence, no saving or live-session fallback. Add a failing fixture before implementation; a missing new helper is RED, not a loader error to conceal.

In kcs_gui add a Đường tự nhiên row beside the existing drawing inputs, with read-only layer-name text v_duongtunhien and Chọn button f_duongtunhien. Bind a literal pld/pick request in gui-actions and set_tile from gui-lay-get in gui-fill, using the EXACT existing escaped label in gui-common-keys. Do not use a layer-count list, multilayer modal or a Text TK/guide pick. Reuse generic picking and existing common-key persistence unchanged for this slice. Keep src/inputs/keys.lsp unchanged.

Implement the small ground collector/read/comparison helpers and kb-ground-demo in k98-side.lsp. Compute ground Y by interpolation only on actual finite straight segments whose exact X interval contains the queried X; special-case exact endpoint queries so a shared vertex contributes one intersection. Filter actual hits by the station circle and optional WCS window before counting competing heights; do not let ground in another row create a false ambiguity. A vertical interval or numerically degenerate segment that crosses the query domain is unprovable, not a divide-by-zero or an ignored competitor. Use the existing 1e-12 denominator scale from cp-k98-bot only to refuse unsafe division, never to expand a segment's X coverage. Multiple distinct in-domain hits are ambiguous; do not select the highest/lowest/nearest. Two distinct ground entities covering the same local query remain ambiguous even if coincident; duplicate references to the same ENAME are counted once. Preserve entity identity instead of flattening all ground into a tolerance-deduplicated cloud.

Ground reads must prove supported straight open geometry, positive XY normal, numeric coordinates and constant source plane; reject fitted, bulged, closed, 3D/nonplanar or unreadable candidates rather than inventing chords. Reuse kb-bottom-plane and tb-segs, explicitly normalizing polyline points to their proven plane because their returned Z may be zero regardless of Elevation. For LINE verify both endpoint Z values. A ground record must be inside the captured source scope, visible, on the exact chosen layer, in the source side's proven drawing space and plane, and locally relevant to its station circle. Use source-box/X tests only as broad filters; admit the actual interpolated hit only if cp-dap-point-p accepts it. Known unrelated spaces/planes are excluded; unresolved metadata or a relevant unsupported competitor refuses this side instead of silently licensing another height. A locked but visible ground layer is read-only and need not be unlocked. Compare drawing Y, not Z/Elevation. The final decision is strict numeric top-Y less than ground-Y, without an added height epsilon; equality never extends.

In kb-extend-run add local ground variables and sides-only validation requiring exactly one configured ground layer. After station centres are known, call kb-ground-records once for a pre-run snapshot. Inside a GUI operation its selection comes from cp-window-ssget with the existing captured zone, exact chosen layers and no type restriction; outside GUI use ssget X with bc-lay-str and that exact one-layer filter. Recheck literal layer membership/visibility, obtain boxes through guarded bc-ent-box, and retain records whose box meets an admitted station circle. A selection/visibility/box failure that prevents safe localization returns an error before output; never silently omit a possible competitor. Later unsupported geometry with a known box produces a local refusal, not a global K98-source error. Never infer ground from Đường hiện trạng, output layers or a remembered sample ENAME, and never fall back to all layers.

For ground station ownership, use cp-k98-buckets on one ground record at a time with the selected centres/registration rows, dynamically localizing its diagnostic global. A uniquely assigned other station is irrelevant; an ambiguous assignment whose box can affect this station refuses this side. This reuses the existing nearest-circle ownership policy instead of borrowing a profile from another section at the same X. Keep existing K98 bucket/classification and source-shape refusal behavior unchanged. Immediately after each successful kb-side-out, call kb-side-ground-check with the spec, raw source record, bucket centre, radius, collected ground records and rrows; append to specs only for the affirmative ok result. For above/equal and ground-only errors print a concise reason with source identity, station/side and queried X; include the two Y values when known. These cases skip that side without setting the caller's *CP-K98-WHY*. An absent/invalid configured layer refuses sides mode before any Undo group or output-layer creation. Retain normal K98 source/ownership failures as existing global refusals. Counts/readback operate on filtered specs; if no spec survives, create no layer/entity/Undo group. Change the sides success wording so one admitted edge is not described as two extended edges.

Do not retarget native EXTEND to ground, change its tokens, modify copy construction/readback or revise source classification. Ground is an admission condition only. All new validation runs before creation of side copies. Leave the bottom branches, K95 rays/clipper, fixed-layer behavior and error/Undo lifecycle unchanged.

The tracer native check must traverse captured GUI callback -> production field bind with deterministic pick input -> production snapshot save/load -> existing h566-op-morongbienk98/kb-extend-run -> the new ground gate. In the isolated fixture process only, supply known entity/registration reads and record native writer/command boundaries where Core Console lacks desktop behavior. Assert that exactly the admitted side reaches copy/EXTEND and above/equal reaches neither. Do not replace the production ground calculation, spec builder, classification or admission branch. Report this as fixture-backed action integration, not actual desktop EXTEND acceptance.
  </action>
  <verify>
    <automated>python -I -X utf8 scripts/check_k98_ground.py --native --tracer</automated>
    <automated>python -I -X utf8 scripts/check_drawing_inputs.py --inputs-only</automated>
    <done-evidence>Record RED and GREEN native outcomes separately; an unavailable native host is PENDING and must be reported, not converted into a pass by offline checks.</done-evidence>
  </verify>
  <done>The new GUI pick is reachable and persistent, and the existing sides action admits only a proved strictly-below candidate before any copy/EXTEND. Positive and negative tracer fixtures pass in actual AutoLISP, or the exact native blocker remains explicitly PENDING. Sources and bottom mode are not changed by the gate.</done>
</task>

<task type="auto" tdd="true">
  <name>Task 2: Clear the ground input transactionally without touching station calibration or other fields</name>
  <files>src/hoang_566.dcl, src/screens/pld.lsp, src/screens/main.lsp, src/inputs/layers.lsp, scripts/check_k98_ground.py</files>
  <behavior>
    - The new Xóa control emits a literal field-clear request for Đường tự nhiên and routes through the existing main loop.
    - Successful clear removes only this field's layer/sample and persists nil; failed storage restores its prior layer/sample with the existing rollback behavior.
    - Ground pick/clear does not invalidate *CPDG-OFF* or *CPDG-TK-OFF*, alter K98/other layer selections, or enter the multilayer dialog.
  </behavior>
  <action>
Extend the native callback/clear regression before editing the UI behavior. Add c_duongtunhien Xóa beside the natural-ground picker, following the station-page single-field layout. Register a literal pld/natural-ground/field-clear callback in gui-actions. Expand only c:H566's field-clear allowlist to admit this existing common key in addition to gui-text-keys; keep unrelated requests refused. In gui-clear-field include the ground key in removal of its own *GUI-ROWS* sample, while retaining the function's saved-state rollback and unchanged calibration-specific cond clauses. Do not add a single-field registry abstraction or move the natural-ground key into gui-text-keys. Keep existing generic pick replacement and cancel behavior.

In scripts/check_k98_ground.py capture/evaluate the actual callback string using the existing check_finish_line.py technique. Exercise production gui-clear-field under an isolated mocked persistence failure as well as success, restoring test overrides within the isolated process. Assert exact preservation of the two calibration scalars and unrelated field/sample associations. GUI geometry remains unexecuted on desktop; no live host access is a valid way to satisfy this test.
  </action>
  <verify>
    <automated>python -I -X utf8 scripts/check_k98_ground.py --native</automated>
    <automated>python -I -X utf8 scripts/check_drawing_inputs.py --inputs-only</automated>
  </verify>
  <done>Ground can be picked, replaced and independently cleared with persisted state and rollback; only its own sample is removed. Station calibration and all existing single/multilayer fields retain their previous behavior.</done>
</task>

<task type="auto" tdd="true">
  <name>Task 3: Enforce persisted single-layer cardinality and complete fail-closed/native regressions</name>
  <files>src/screens/snapshot.lsp, src/functions/k98-side.lsp, scripts/check_k98_ground.py</files>
  <behavior>
    - Snapshot natural ground accepts nil or exactly one nonempty layer string; multiple names, wrong shapes and duplicate keys are rejected without partial state mutation. Old valid snapshots lacking ground clear stale ground through the existing load behavior.
    - Attempting to save an invalid multilayer natural-ground value fails before setenv and preserves the previous stored settings; no truncation to the first layer occurs.
    - Ground demo covers below/above/equal, a representable tiny positive below-gap, reversed/sloped segments, shared endpoints, missing coverage, a positive X gap, vertical/degenerate comparisons, distinct ambiguous hits and independent left/right decisions.
    - Fixture integration verifies missing/ambiguous ground on one side cannot erase an approved opposite-side spec, unsupported relevant geometry cannot silently disappear, and no survivors reaches no writer or native EXTEND.
    - Bottom operation does not read or require natural ground, and the existing bottom K95 ray/clipping implementation is preserved.
  </behavior>
  <action>
Extend the failing snapshot tests first. In gui-snap-ok route the natural-ground key through the same single-layer shape check as text keys, without changing gui-text-keys or the generic validation for other fields. In gui-snap-save detect a nonempty invalid natural-ground value before the native setenv write, diagnose it and return nil without overwriting the previous snapshot. Keep cleared values canonical nil and preserve the existing schema/store. No gui-snap-load rewrite is needed: its construction of a fresh *GUI-LAY* already clears absent common fields. Test that fact, including rejection of malformed snapshots before assigning any globals.

Complete kb-ground-demo and the one checker rather than creating a test framework. The demo runs pure production computations and restores every global it binds; failure messages name the case and it returns T only when all assertions pass. Add native fixture checks for real LINE, straight LW/heavy 2D ground reads, differing plane, mismatched/unknown OwnerID, hidden/off-zone sources, relevant bulge/unsupported input, surveyed coordinate offsets and an actual interpolated point outside the local circle/window despite a source-box overlap. Include another registered station at the same X: its uniquely owned ground must not license this side or falsely make this side's local ground ambiguous; a tied ground station assignment must refuse only the affected comparisons. Check exact finite X coverage so the small positive-gap case cannot be hidden by a tolerance. Exercise both permutations of each left/right decision and source order; verify the helper does not mutate the shared source-refusal global. Keep all entity fixtures and any adapter substitutions confined to the separately launched unsaved Core Console.

The checker offline mode must validate unique new DCL keys, callback/display wiring, the retained common-but-not-multi/text classification, snapshot cardinality guard, and placement of the per-side approval before specs append. Use parsed function regions and positive wiring/behavior assertions rather than file-wide negative greps or counts of comment text. Reuse source-format/manifest/public-command checks. Compare the untouched bottom-mode regions and every pre-existing k98-side definition against the read-only git show f12c86b baseline; the only k98-side production additions are the new ground helpers/demo. For bienk98.lsp parse the enclosing bottom-spec progn identified by its kb-out-sides call and the bottom-publication progn identified by its H566_dayk98 fixed-layer call, and compare those complete forms rather than the whole shared function. Keep the protected loader, keys, role and K98-layer modules byte-identical to the baselines below. A pre-existing/user change is a reported discrepancy, never permission to reset or overwrite it. Do not modify older regression scripts to appease failures.

Run all offline controls, the isolated ground runner and the existing isolated H3 lift runner. Do not execute the desktop-attaching K95 scripts. If their fixture body is reused, it may only be extracted into the new runner's separate isolated console and must not execute their surrounding COM setup; otherwise report that older K95 native control was not rerun. Run bound GitNexus detect-changes for the pending diff and inspect affected files; an empty AutoLISP mapping still carries the recorded UNKNOWN limitation. No commit is permitted after that check.
  </action>
  <verify>
    <automated>python -I -X utf8 scripts/check_k98_ground.py</automated>
    <automated>python -I -X utf8 scripts/check_k98_ground.py --native</automated>
    <automated>python -I -X utf8 scripts/check_drawing_inputs.py</automated>
    <automated>python -I -X utf8 scripts/check_legacy_source.py</automated>
    <automated>python -X utf8 scripts/check_finish_line.py</automated>
    <automated>powershell.exe -NoProfile -NonInteractive -File scripts/check_k98_lifts.ps1</automated>
    <automated>git diff --check HEAD --</automated>
    <automated>node .gitnexus/run.cjs detect-changes --scope all --repo autolisp</automated>
    <human-check>Do not perform automatically. After explicit user authorization on a disposable DWG, APPLOAD through the unchanged entry, choose one natural-ground layer in H566 > Vẽ hình, test below/above/equal and mixed left/right cases, then missing/ambiguous ground, cancel/replace/clear/reopen, source and CLAYER preservation, one-U Undo, and the unchanged mở rộng đáy k98 button. Real DCL, native EXTEND target/readback and whole-operation Undo remain pending until that session.</human-check>
  </verify>
  <done>Single-layer persistence and all stated fail-closed edge cases have a runnable regression; offline and isolated-native results are separately recorded with truthful blockers. Existing source-format/GUI/finish-line/H3 controls pass; bottom implementation and protected modules are unchanged. No live drawing or git mutation occurs.</done>
</task>

</tasks>

<verification>
Commands assume cwd at the checkout root. Never substitute the configured pytest command: this feature has no pytest suite. The new checker is created first in Task 1, so its automated path is grounded in this plan, not assumed to exist already.

Recorded pre-change baselines:
- python -I -X utf8 scripts/check_drawing_inputs.py: PASS, 9 offline checks.
- python -I -X utf8 scripts/check_legacy_source.py: PASS portable literals/format.
- python -X utf8 scripts/check_finish_line.py: PASS offline contracts; desktop acceptance explicitly PENDING. This existing script does not support isolated Python imports without its normal script path, so retain this successful command verbatim.
- DCL keys f_duongtunhien, v_duongtunhien, c_duongtunhien: 0 occurrences each before implementation. New helper definitions kb-ground-y, kb-ground-read, kb-side-ground-check and kb-ground-demo: 0 each. The new checker must require the exact new definitions/wiring rather than a gate that already passes on old source.
- The exact pending-tree whitespace command git diff --check HEAD -- passes on the initial clean source tree. It is only a preservation/hygiene control, never evidence that this feature exists; the new native behavior and source-wiring checks supply that evidence.
- Core Console is installed and scripts/check_k98_lifts.ps1 is an inspected isolated runner. Their native tests were not run during planning. The existing K98/K95 PS1 runners attach to desktop and are prohibited under this task's authorization.

Protected-file SHA-256 baselines (assert unchanged in the new offline checker):
| File | SHA-256 |
|---|---|
| src/hoang_566.lsp | 5186dbe3286642be5e5c9408c7637371dc42b3885026550062f7ab3a5a7c93ec |
| src/inputs/keys.lsp | 7bde13f7b99ede23c5c9ea0c7c96d47d9aed002768315a0fbc17f073c79d8b80 |
| src/functions/k98-layers.lsp | 6080203a530be46495d9df2aca2bc02470d22575ca391431eae2169a07cd0089 |
| src/functions/station-roles.lsp | 09a41870f811d1d91ce697abbea5f933d91427a0b29d5323f13a1716bd87d53e |

Report four distinct outcomes: offline source contracts; native production helper/demo execution; fixture-backed callback/persistence/action integration; desktop DCL/real EXTEND/one-U UAT. Only the first three can run under current authorization, and native unavailability is PENDING. Keep concrete command exits and failure labels; no unverified PASS.
</verification>

<threat_model>
ASVS level 1; configured blocking threshold high. Unmitigated high/critical findings block completion. This local CAD feature has no new remote/authentication surface.

## Trust Boundaries
| Boundary | Description |
|---|---|
| GUI/persisted data -> exact layer selection | Layer value must remain one explicit name; invalid saved data cannot broaden source selection. |
| Drawing geometry/ownership -> side mutation permission | Untrusted or ambiguous profile geometry must not authorize an extension or cross a station/space/plane boundary. |
| Admitted specs -> native writer/EXTEND/Undo | Only the run's new approved copies may be changed/cleaned; sources and other Undo groups remain intact. |
| Verification process -> CAD host | Separate isolated native execution only; desktop documents are outside authorization. |

## STRIDE Threat Register
| Threat ID | Category | Component | Severity | Disposition | Mitigation Plan |
|---|---|---|---|---|---|
| T-261104-rvi-01 | Tampering | Ground comparison and specs admission | high | mitigate | Task 1 proves finite same-X geometry, unique local hit, ownership/plane and strict Y inequality before appending a spec; missing/ambiguous cases never create a copy. Task 3 pins adversarial cases. |
| T-261104-rvi-02 | Tampering | Snapshot/field selection | medium | mitigate | Existing literal requests, existing replacing picker, Task 2 transactional clear and Task 3 single-layer save/load validation; use exact escaped layer gathering with no all-layer fallback. |
| T-261104-rvi-03 | Tampering | Source/output/Undo ownership | high | mitigate | Task 1 leaves source classification, bottom branches, writer, tracked-owned cleanup and readback/Undo lifecycle unchanged; protected-file/region comparisons and fixture writer-boundary checks guard this. Desktop preservation/Undo acceptance remains explicitly pending. |
| T-261104-rvi-04 | Denial of Service | Ground scan | medium | mitigate | Gather the chosen layer once before output, reuse captured zone and source-box/circle/X broad filters; no per-side whole-drawing rescan or unbounded extrapolation. Native runner has a 60-second child-process timeout. |
| T-261104-rvi-05 | Tampering | Verification/live AutoCAD | high | mitigate | All tasks prohibit desktop COM attachment/SendCommand and desktop-attaching PS1 execution; new native runner uses an isolated profile, no user DWG and no saves/trust changes. |
| T-261104-rvi-SC | Tampering | Package installation | high | mitigate | No package installations, new dependencies or installer tasks are permitted. Existing Python standard library and installed AutoCAD runtime suffice. |
</threat_model>

<source_audit>
| SOURCE | ID | Feature/constraint | Plan/task | Status/notes |
|---|---|---|---|---|
| GOAL | Quick request | One natural-ground layer and conditional K98 side extension | 01 / Tasks 1-3 | COVERED; quick goal supplied by request, not a new ROADMAP phase. |
| GOAL | Existing ROADMAP | Original low-line geometry fix | Separate milestone | EXCLUDED from this quick scope; no LOW-01/LOW-02 completion claim or ROADMAP edit. |
| REQ | SAFE-01, SAFE-02, SAFE-03 | Preserve sources, current layer and owned Undo | 01 / Task 1 invariants, Task 3 controls/UAT | COVERED as existing safety constraints; real drawing acceptance is not fabricated. |
| REQ | TEST-01 | Small runnable regression, explicit evidence limits | 01 / Tasks 1-3 | COVERED by demo, one checker and existing controls; original low-line reproduction remains separate. |
| RESEARCH | Live-source discovery | Existing natural-ground common key/picker/persistence; no reusable unique Y-at-X helper; straight-source readers, ownership/circle constraints; safe isolated tooling | 01 / Tasks 1-3 | COVERED; Level 0 internal discovery, no new dependency or external integration. No quick RESEARCH.md exists. |
| CONTEXT | Request: input one layer | Visible single-layer pick/replace/clear/save/load | 01 / Tasks 1-3 | COVERED; no quick CONTEXT.md or D-NN decisions supplied. |
| CONTEXT | Supplied interpretation | Original top at same X; strictly below only; independent sides; missing/ambiguous fail closed | 01 / Tasks 1 and 3 | COVERED; ground is only the pre-extension admission test, not a new target. |
| CONTEXT | Execution restrictions | No commit/stage/push/branches/live drawing; preserve BOM/CRLF, H566/manifest and minimal scope | 01 / All tasks | COVERED; no deferred features added. |
</source_audit>

<success_criteria>
- One natural-ground layer is reachable through the real H566 request path and persists under its existing key, with independent clear and rollback.
- Only each individually proved strictly-below side is copied/extended by the original sides action; equality, above, missing coverage and ambiguity cannot authorize output or disable a valid opposite side.
- The bottom operation requires no natural-ground input and retains its existing K95 clipping. No source/loader/classification/current-layer/Undo contract is changed.
- The demo and checker run without a live drawing; evidence clearly distinguishes fixture integration from real desktop behavior. Any pending native or human verification is named, not hidden.
- Only the listed implementation files are edited; all code remains unstaged/uncommitted, and ROADMAP.md/configuration/project instructions remain untouched.
</success_criteria>

<output>
Return changed paths, actual verification commands/results, graph UNKNOWN limitations and outstanding desktop UAT directly to the orchestrator. Leave all source changes pending; do not stage, commit, push, change branches or write ROADMAP.md. Planning output is this quick PLAN.md only.
</output>
