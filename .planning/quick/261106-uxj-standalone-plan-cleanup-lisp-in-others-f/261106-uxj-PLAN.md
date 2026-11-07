---
phase: quick-261106-uxj
plan: "01"
type: execute
wave: 1
depends_on: []
files_modified:
  - others/binhdo-gon.lsp
  - others/check-binhdo-gon.ps1
autonomous: true
requirements: [SAFE-02, SAFE-03]
estimate:
  tokens: 36000
  raw_tokens: 36000
  tasks: 3
  confidence: low
must_haves:
  truths:
    - "BDGON loads independently of H566 and offers Net/Khoa/Lytrinh/Phu on top-level ModelSpace entities only."
    - "The default preview covers all ModelSpace, including stations outside the filename's Km30–32 range; deletion still requires exact candidate review and a fresh explicit Yes."
    - "Net needs no centerline: it retains one whole source from a same-layer, nearby, bidirectionally full-length matching set, using a user-confirmed maximum gap defaulting to 1 metre."
    - "Unknown labels, ambiguous mixed-layer assets, explicit protections, bridges, box culverts, underpasses, and xrefs are not bulk-deleted."
    - "No/Enter/Esc before approval makes no drawing changes; approved edits are reversible with one owned Undo group, with original layer locks and current layer restored."
    - "Completion evidence comes from actual existing DWG handles and AutoCAD desktop readback, not static checks alone; the drawing is never saved automatically."
  artifacts:
    - path: others/binhdo-gon.lsp
      provides: "Standalone c:BDGON, private bdg-* helpers, native smoke readback, and concise header usage"
      contains: "c:BDGON"
    - path: others/check-binhdo-gon.ps1
      provides: "Quick source-format checks and an adapter that verifies real desktop AutoCAD results without performing deletion"
  key_links:
    - from: "c:BDGON"
      to: "mode-specific candidates -> common protection/preview/approval gate -> native whole-entity deletion"
      via: "one shared commit path, not four independent erasers"
    - from: "Net representative selection"
      to: "native vlax-curve closest-point/tangent checks in both directions"
      via: "a retained, directly matching representative for every proposed deletion"
    - from: "Lytrinh tick candidates"
      to: "strict station parser and neighboring retained-label veto"
      via: "unambiguous spatial association, never block name alone"
    - from: "others/check-binhdo-gon.ps1"
      to: "bdg-smoke in the attached desktop AutoCAD"
      via: "Marshal.GetActiveObject, native SendCommand readback, and a bounded temporary report"
---

<objective>
Deliver an independent AutoLISP cleanup command for a plan drawing intended for Google Maps, without changing H566 or implementing map export.

Implement D-01 through D-09 below. The latest user decision replaces the original axis-relative thinning rule: Net keeps either representative of nearby matching lines and does not ask for a centerline. The chosen default processing scope is all ModelSpace, not the visible viewport.

Output: one standalone LSP plus one small static/native verification script. Work sequentially in the current checkout. Do not commit, stage, switch branches, change settings, save the DWG, or modify existing H566/legacy files. The planner writes only this plan; the parent dispatches implementation separately.
</objective>

<execution_context>
GSD Quick, three sequential tasks in one plan. Runtime prompts and the final human check remain required even though implementation has no separate checkpoint task. Do not auto-answer destructive confirmations. This plan's no-commit/no-save instructions override execution workflow defaults.
</execution_context>

<context>
@CLAUDE.md
@.claude/CLAUDE.md
@.planning/STATE.md
@others/cdx.lsp

## Locked decisions carried from the task

No separate CONTEXT.md or RESEARCH.md was supplied. These D-IDs label the supplied decisions for traceability; they do not introduce new user choices.

| ID | Decision |
|---|---|
| D-01 | New independent `others/binhdo-gon.lsp`; one public command `BDGON`, modes Net/Khoa/Lytrinh/Phu; no H566 dependency or source/loader edits. |
| D-02 | Default to all top-level ModelSpace, including Km8 onward. Allow an explicit entity subset for controlled tests/manual disambiguation; never silently restrict to viewport or filename chainage range. Exclude layouts and block/xref definitions. |
| D-03 | Ask for exact sample layers and protected selections, show highlighted candidate counts/reasons, and ask a deletion confirmation defaulting to No. No database changes before explicit approval. |
| D-04 | Latest replacement: no tim/centerline selection or outside-versus-axis ordering. Keep either source of nearby same-layer full-length matches. Native closest points/tangents, bidirectional coverage, default maximum gap 1 m confirmed/configurable at the prompt, and no transitive deletion of every representative. Whole entities only; disclose sampling limits. |
| D-05 | Khoa targets only unwanted content on explicitly approved local locked layers. Restore locks; never automatically erase arbitrary locked-layer content or manipulate xrefs. |
| D-06 | Lytrinh keeps exact 100 m stations, strictly parses station text after MText formatting removal, keeps unknown/compound labels, and removes AeccTickLine markers only with unambiguous association and no nearby retained 100 m label. |
| D-07 | Phu requires accepted exact layers or individually selected ambiguous annotations. Protect bridges/box culverts/underpasses and explicit protected objects. Suggestions use only the leaf layer name, never a Taluy prefix. Preserve unknown Cong/la_CONG/Chu thich cong content; no broad culvert keyword destruction or large legacy-font transliterator. |
| D-08 | Owned Undo, Esc/error cleanup, current-layer and lock restoration; no save, purge, block explosion, reference detach/bind/edit, source reshaping, trimming, or joining. Skip unsupported objects. |
| D-09 | Quick static UTF-8/single-BOM/CRLF/parenthesis/diff checks, then actual desktop AutoCAD with existing objects and readback. No simulated geometry, mock runtime, Core Console substitution, or invented PASS. |

## Grounding and mutable external state

- Read-only handoff survey identified AutoCAD 25.0, quiescent true, CMDACTIVE 0, empty CMDNAMES, UNDOCTL 53 with no open group, INSUNITS 6 (metres), CLAYER `Texttinhtoan`, DBMOD 29. Re-observe these values before live work; do not reset DBMOD or infer a saved/clean drawing.
- Expected active document, expressed relative to the checkout root for identity checking only: `../../cty566/HuuNghi-ChiLang/HCL-DP-RS-PLA-Km30+087-Km32+000-DR-D-BINHDOTUYENCHINH V1.dwg`. Resolve this reference to compare with the attached document's actual FullName, and display that FullName at execution. If identity differs from the handoff, stop mutations and have the user identify the intended document. Do not open another drawing or treat this external path as a source-edit target.
- The survey counted 17,714 ModelSpace entities, 150 used layers out of 1,119. Counts are observations, not constants or deletion targets. `DP-BD-TenCoc` contains 4,064 MText, 2,235 AeccTickLine INSERTs, and 23 WIPEOUTs. Labels such as `8+000` occur far from Km30; whole-ModelSpace preview intentionally includes them.
- `timmoi` has 14 polylines including approximately 0.75 m paired lines. Treat these only as candidates on a user-approved exact layer, not an axis. `DP-BD-Tuyen` has two residual polylines; neither layer is a reference-axis requirement.
- The sole observed locked layer, `XR_KS 30-34|layer_vbd`, is frozen and has no top-level objects. Khoa must safely show zero eligible content for that case. Do not unlock/thaw it or delete an xref to manufacture a positive test.
- Xrefs `FRAME_A3`, `XR_KS30-34`, `XR_TaluyHN-CL`, `Xrefcong` and all reference-dependent content are protected. Bound/imported local entities are not xrefs merely because their names contain XR, but still need exact-layer/protection checks.
- The bound prefix `XR_Taluy HN-CL$0$` appears on road edges, markings, and structural objects too. It never authorizes deletion. Suggested slope leaf names are exactly `ta luy`, `Taluy`, `Talus`; leaf names containing the recognized `-TL--Match`/`-TL--Bench` convention are suggestions requiring accepted exact names. Suggested standalone drain names are exactly `ranh chan muoc`, `ranh thoat nuoc`, `RANH VAI DUONG`, `Ranh Thu Nuoc`, `Loại bậc nước`.
- `Chu thich cong` includes generic `label-mi` and `label` blocks reused for drains and culverts. Inspect attributes read-only and let the user select specific drain-only annotations; block name or legacy encoded text alone is not classification evidence. `TD=32+709.81`, `23`, `25=H5`, `27D` remain ambiguous/nonstation labels.
- GitNexus concept lookup was empty with a Windows FTS dependency warning; impact on the proposed LSP was target-not-found/risk UNKNOWN. Text search found no existing `bdg-`, `BINHDOGON`, or `binhdo-gon` namespace. No established callers/processes can be asserted. Repeat impact before source edits and text-confirm UNKNOWN; do not present it as LOW. Only unrelated legacy `others/cdx.lsp` exists; do not load/reuse its unsafe command lifecycle or alter it.
- Planning-time status: branch `fix/noi-net-thap`, existing modified `CLAUDE.md`, untracked `.claude/worktrees/`; preserve them. Both deliverable files are absent. No usable pytest suite exists. Graphify is disabled. No package installations or new external-service integration are needed; Autodesk native API coverage is not a service-integration checkpoint.
- Level-1 native documentation check confirmed `vlax-curve-getClosestPointTo` uses WCS and must omit/set nil for extension. A nil/native error is a refusal, not a successful match.
- Estimate calibration returned factor 1, sample_count 0, confidence low. The 36,000-token estimate assumes three tasks and actual desktop verification.

## Execution dependency

Task 1 creates the complete Phu preview-to-Undo path and the real-result verifier. Task 2 expands that same path with Net. Task 3 adds Khoa and Lytrinh and performs the final native acceptance matrix. Both files have one sequential owner; no parallel dispatch.
</context>

<tasks>

<task type="tracer" tdd="true">
  <name>Task 1: Ship the guarded Phu cleanup path end to end</name>
  <precondition>Before any desktop interaction, the attached AutoCAD document identity is confirmed, IsQuiescent is true, CMDACTIVE is 0, CMDNAMES is empty, and UNDOCTL enables grouped Undo without an already-open group; recheck after each interactive run.</precondition>
  <files>others/binhdo-gon.lsp, others/check-binhdo-gon.ps1</files>
  <behavior>
    - APPLOAD is side-effect-free apart from definitions/help; the standalone command works without loading H566.
    - All-ModelSpace preview uses exact accepted layers and excludes protected/reference/layout entities. Enter/No and Esc leave entities, layer flags, and current layer unchanged.
    - Prefix-only Taluy matches never become accepted layers. Ambiguous culvert annotation blocks cannot enter bulk deletion merely by sharing a selected layer.
    - A confirmed narrow Phu selection deletes only its reviewed handles; one U restores them and original entity/layer state. Locked-layer content is retained outside the explicitly approved Khoa path.
  </behavior>
  <action>
Per D-01/D-09, create only the two listed files. First run GitNexus impact for the proposed file and each existing bdg-* symbol before modifying it; use targeted text search to resolve target-not-found/UNKNOWN, report any HIGH/CRITICAL warning, and keep existing source untouched. Implement native AutoLISP with private bdg-* helpers, local variables, vl-load-com, and only c:BDGON as a public command. Preserve exactly one UTF-8 BOM and CRLF in the LSP. Add concise Vietnamese header usage, the four mode meanings, ModelSpace default, preview/Yes/No/U/Esc flow, and unsupported-object limitations. Do not invoke code/tests on load.

Per D-02/D-03, establish a common command flow: select mode; display the document and ModelSpace scope, with an explicit Chon subset option for narrow tests; accept sample-derived exact layer names and show the accepted list; collect explicit protected entities and any additional protected exact block/layer names; classify; highlight proposed deletions transiently; print scanned/eligible/protected/ambiguous/unsupported/candidate counts by exact layer and representative reasons; permit narrowing to selected candidate handles; ask a fresh Yes/No question defaulting to No. Empty, stale, canceled, or zero-candidate approval does nothing. Per D-04, there is no axis or centerline input. All non-Khoa modes retain locked-layer entities and report that exclusion. Use model owner identity in addition to selection filters, not viewport visibility. All methods must revalidate the same live document, entity ownership, candidate data, and protections immediately before deletion; changes invalidate the preview and require another confirmation.

Per D-07, implement Phu as the first complete path. Extract the layer leaf after the last reference delimiter or bound delimiter of the form dollar/digits/dollar. Compare normalized case/whitespace against the exact slope/drain names recorded above. The bound prefix itself is never a slope match. Match/Bench conventions propose an exact-layer list only; the user accepts that list before classification. Show actual original full layer names in every preview. Never auto-accept suggested layers. Unknown layers need samples or typed exact names, without wildcard expansion. Bridge/box-culvert/underpass name indicators, explicit protections, and all reference objects outrank deletion requests. For name-based protection, compare case-normalized full layer names and effective block names with separators normalized to spaces against explicit structural tokens/phrases: CAU/CẦU/BRIDGE, CONG HOP/CỐNG HỘP/BOX CULVERT/BOXCULVERT, HAM CHUI/HẦM CHUI/UNDERPASS. Unreadable or generic structural-layer/block names remain unresolved and require manual protection/selection; name checks are additional vetoes, not evidence that an unrecognized asset is disposable. These checks protect objects rather than destructively classify them. On shared/unknown structural layers such as Cong/la_CONG/Chu thich cong, bulk erasure is unavailable: require individually selected, user-identified plain drain annotations, display TEXT/MTEXT content or block attributes, and retain anything unresolved or structurally protected. Generic INSERTs are not bulk-erased by name; eligible manually identified annotation INSERTs are whole top-level objects only, without opening/exploding/editing the definition. Do not build a legacy-font conversion subsystem.

Per D-08, use one guarded commit helper for every mode. Capture current layer, touched system variables, relevant layer properties, and the original error handler. Before approval, permit only reading and transient highlighting. After approval, verify Undo readiness, start and record ownership of exactly one Undo group, perform native whole-entity erasures, read back the actual erased handles, restore locks/system variables/highlights, and close only that group. Failed erase/readback or Esc/error after mutation must roll back only this run's edits and restore state; never issue blind U/END against an unowned group. Refuse if Undo is unavailable or another group is active. Do not save, purge, modify reference data, or modify retained entity geometry. Print actual deleted/skipped counts, not the proposal count as success.

Per D-09, create the smallest verification adapter rather than a test framework. Its -Static switch checks strict UTF-8, exactly one leading BOM, CRLF with no stray newline/BOM, parenthesis balance respecting strings/escapes/comments, and whitespace/diff diagnostics; it also syntax-checks the PowerShell file. These are source checks only. Its live parameters are -Case Phu/Khoa/Net/Lytrinh and -Expect No/Deleted/Undone/Esc. Live mode runs static checks first, attaches using Marshal.GetActiveObject('AutoCAD.Application'), validates the expected document/idle state, and invokes only the read-only AutoLISP expression bdg-smoke through SendCommand, with a generated temporary report path and bounded wait. A missing report, timeout, unavailable desktop, missing case evidence, wrong document, or absent positive deletion is a failure, never a static-only success. Resolve source locations from the checkout/script location; do not embed this checkout's absolute paths or change execution policy.

Implement the private native helper signature (bdg-smoke report-path expect), callable as an expression rather than another public command. Maintain the latest real run's in-memory audit: document identity, mode/scope/layers/options, full ModelSpace entity/handle snapshot and relevant layer flags before the run, exact preview/approved/protected handles, actual deleted handles, and owned-group/cleanup outcome. The helper reads actual entget/COM state and reports whether only approved handles differ, retained entities and layer flags are intact, the required stage occurred, and no owned group remains open. Deleted/Undone expectations require a nonempty approved set; zero work cannot pass them. No/Esc require unchanged drawing data; Undone requires original handles/data restored. The adapter only reads that native evidence and parses a bounded data report without evaluation; it never submits Yes, erases objects, changes locks, creates geometry, or runs an emulator. Remove its temporary report afterward. Keep operator observations independent of the classifier so self-consistency is not treated as proof that selection was correct.
  </action>
  <verify>
    <automated>powershell.exe -NoProfile -File others/check-binhdo-gon.ps1 -Static; powershell.exe -NoProfile -File others/check-binhdo-gon.ps1 -Case Phu -Expect Undone</automated>
    <human-check>In the real desktop, APPLOAD the new standalone file. First preview approved exact Phu layers over all ModelSpace, inspect counts/highlights, choose No and check -Case Phu -Expect No; repeat with Esc and check -Expect Esc. Then use Chon to approve only a few existing unwanted Phu handles, including a nearby retained/protected object for contrast; confirm Yes, read back with -Expect Deleted, run one U without intervening drawing edits, and finish with the automated Undone check above. Record actual FullName, exact handles/layers, before/after values, and visible result. Do not run a whole-ModelSpace deletion as a smoke test.</human-check>
  </verify>
  <done>Phu's complete native selection/preview/approval/deletion/Undo path is demonstrated on existing approved objects; prefix and protected-asset vetoes are exercised. Source format checks pass and no H566 file changes. Any unavailable cancellation-after-mutation case is explicitly recorded as unverified, not inferred from canceling the approval prompt.</done>
</task>

<task type="auto" tdd="true">
  <name>Task 2: Add same-layer nearby full-length thinning without a centerline</name>
  <files>others/binhdo-gon.lsp, others/check-binhdo-gon.ps1</files>
  <behavior>
    - The selected same-layer approximately 0.75 m pair can propose one deletion at a confirmed 1 m gap without asking for tim; either original may remain.
    - Reversed source direction is allowed. Different layers, far opposite sides, partial overlaps/extra tails, crossings, unsupported curves, and ambiguous projection matches are retained.
    - Every deletion directly matches a representative that survives the batch; chains of pairwise proximity cannot delete both sources or expand beyond the confirmed gap.
    - No, Esc, actual deletion readback, and one-U restoration follow the already-proven shared gate.
  </behavior>
  <action>
Per D-04, add Net through the existing common path, not a second mutation routine. Before implementation, identify real approved source handles and establish the expected keep/delete relationship by desktop inspection; make the native case check fail until that path exists. Ask for exact source layer samples and a positive maximum gap in drawing metres, default 1.0, and print the accepted threshold prominently. Reconfirm units if INSUNITS is not metres. There is no centerline prompt, inferred axis, radial ordering, or need to find an outermost line. Close local full-length matching is the same-corridor guard; do not compare distant road sides or increase the gap silently.

Use native curve objects and vlax-curve-getClosestPointTo with extension disabled, getParamAtPoint/getDistAtPoint, getFirstDeriv, and native distance/point-at-distance functions. Support readable open planar LINE and 2D polyline forms; retain closed, nonplanar, degenerate, unsupported/proxy or ambiguous curves. Respect OCS/WCS/elevation and bulges through the native API rather than rebuilding curves as endpoint chords. Do not flatten unknown geometry. Group candidates by exact layer and use cached native bounding boxes plus a sorted local sweep to prune far or unequal-extent pairs before expensive sampling; do not run a full all-layer all-pairs geometric scan.

Require matching across the complete extent in both directions: include endpoints, every polyline vertex/arc span, and interior arc-length samples with a maximum step no larger than min(0.25 m, gap/4), refining bends as needed. At each projected point require distance within the confirmed gap and locally parallel nonzero tangents, using absolute normalized dot product for reversed direction and a documented 2-degree angular ceiling. Verify continuous monotone projected progress and endpoint coverage in either orientation, rejecting clamped-end matches, missing tails, crossings/branch switches, discontinuities, and unresolved multiple projections. Use native IntersectWith with no extension to veto noncoincident interior crossings; a genuinely coincident full-length duplicate can still match. Any unreadable intersection result is keep/unknown, not permission to thin. If a safe sampling/resource limit is reached, keep/report the entity instead of truncating its check. Disclose in preview/header that sampled curved comparisons are conservative screening, not a mathematical guarantee between samples; unsupported/uncertain cases remain untouched for user selection.

Choose deterministic retained representatives, for example by native handle ordering. An entity may be proposed only when it directly passes both-direction checks against an already-retained representative, never merely another entity slated for deletion. Deduplicate handles and keep representatives/protected selections out of the deletion set. A chain A-near-B-near-C cannot treat A-near-C as true without checking it. Report candidate/retained pairs, gap statistics, rejection reasons, and sampling limits in the existing preview. Apply D-02/D-03/D-08 unchanged: all-ModelSpace preview on accepted layers, optional narrow subset, default No, exact approval, native erasure only, no trimming/joining/replacement geometry. Extend actual-native smoke evidence with direct retained-witness handles and their unchanged native data.
  </action>
  <verify>
    <automated>powershell.exe -NoProfile -File others/check-binhdo-gon.ps1 -Case Net -Expect Undone</automated>
    <human-check>Use an operator-approved actual same-layer pair, initially surveying all ModelSpace at the displayed 1 m threshold. Verify the highlighted candidate and its retained representative without supplying any centerline. Check No/Esc unchanged readback. For deletion use Chon restricted to the approved pair/nearby retained controls, inspect the full extents, confirm Yes, run -Case Net -Expect Deleted, then one U and the automated Undone check. Inspect actual partial-overlap, different-layer, farther-apart, or crossing examples when present; never create geometry to supply a missing case.</human-check>
  </verify>
  <done>The real pair's preview needs no tim, deletes only one reviewed whole source, retains its direct witness, and restores originals with one U. Bidirectional extent/threshold checks and no-cascade representative selection are present and native evidence is recorded. Sampling limitations and unavailable negative-case examples are stated explicitly.</done>
</task>

<task type="auto" tdd="true">
  <name>Task 3: Add Khoa and strict 100 m station cleanup, then complete desktop acceptance</name>
  <files>others/binhdo-gon.lsp, others/check-binhdo-gon.ps1</files>
  <behavior>
    - Khoa lists only approved local locked-layer content; the observed frozen dependent xref-only layer yields zero candidates without unlocking/thawing. Any approved native erasure restores the original local lock flags.
    - Single labels such as 8+000, Km30+100.00 and 30+200 remain; a confirmed simple non-100 m station can be proposed, but 30+099.99 is not rounded into a retained hundred.
    - TD=32+709.81, bare 23, 25=H5, 27D, engineering dimensions and compound annotations remain unknown/kept.
    - A recognized AeccTickLine INSERT is proposed only when one nearby removable station and a unique one-to-one association are proven; a nearby 100 m, protected, unknown, or competing label vetoes its removal.
    - A WIPEOUT or generic annotation block is not deleted merely because it shares the station layer. Whole-ModelSpace preview includes recognized Km8 labels as well as Km30 labels.
  </behavior>
  <action>
Per D-05, add Khoa through the proven shared preview/commit gate. Enumerate only exact explicitly accepted local locked layers and eligible top-level entities in the chosen scope. Exclude dependent layers, reference INSERTs, frozen/off content that would need state changes to inspect safely, proxies, and structural/protected assets. Do not unlock to discover candidates. The surveyed frozen dependent layer yields zero. Only after final Yes, temporarily unlock precisely the approved local layers needed for reviewed deletions; never thaw layers or change their other properties. Delete content, not layer definitions, and restore original Lock values on every exit. Other modes continue to retain locked-layer entities. Exercise the adapter's Khoa No case on the actual xref-only situation; a positive local deletion/Undo check needs an existing separately approved eligible object and cannot be fabricated from the xref.

Per D-06, implement Lytrinh using exact user-approved station TEXT/MTEXT and marker layers, then the existing shared approval/commit gate. First choose real label/tick handles and mark independent expected kept/proposed outcomes for the native check. Retrieve text through native DXF/COM without evaluating it. Strip recognized MText display formatting with a small character scanner: handle escaped literals, balanced groups, common semicolon-terminated formatting commands and paired decorations; preserve visible content and paragraph boundaries. Unknown/unbalanced formatting, stacking, multiple substantive paragraphs or residual annotation content yields unknown/keep. Do not use read/eval on labels or extract the first incidental number.

Use an anchored, case-insensitive grammar equivalent to optional KM plus optional space, one or more kilometre digits, a plus sign, exactly three metre digits, and an optional dot plus decimal digits; permit outer whitespace only. Examples of accepted forms are 8+000 and Km30+160.00. Prefix assignments, station-plus-description, multiple stations, bare integers and dimensions are not accepted. Derive the 100 m test exactly from the validated metre digits and all-zero fractional digits: 000/100/.../900 with a zero fraction are kept. Never numerically round an arbitrary station to a hundred or loosen parsing to increase the deletion count. Display original/plain text, station value and keep/remove/unknown reason for reviewed labels.

For tick handling, recognize only native readable INSERTs whose actual/effective block name is the verified AeccTickLine name on approved marker layers. Prompt for and display the positive proximity radius in metres rather than deriving association from insertion order, the filename, or a global nearest label. Use native WCS text extents and marker position/extent. Evaluate surrounding labels across ModelSpace, including protected/unselected retained 100 m labels, so a scope boundary cannot remove their tick. Require a unique removable station association and one-to-one marker pairing within that radius; competing labels/ticks, unknown nearby labels, unreadable bounds or any nearby retained 100 m/protected label mean keep the marker. Do not erase block definitions, generic annotation INSERTs, or station-layer WIPEOUTs. Send station text and marker candidates together through D-03/D-08, with separate proposed counts and reasons.

Per D-09, finish the header with all mode prompts and the native smoke expression/adapter usage. Re-run static checks after the final edits, reload the actual final LSP, and inspect the real command rather than relying only on direct helper calls. Run the acceptance matrix below using existing objects; do not construct geometry, layers, fake entities, mock runtime, external plugins or Core Console tests. A real locked top-level local case may be checked only if it already exists and is explicitly approved; the surveyed xref-only zero case is not positive lock-restoration evidence. Never widen the deletion test or manufacture locked/reference assets to obtain a PASS. Return concrete missing cases and the exact phrase Chưa xác minh trực tiếp trên AutoCAD whenever required direct validation cannot be completed.
  </action>
  <verify>
    <automated>powershell.exe -NoProfile -File others/check-binhdo-gon.ps1 -Case Lytrinh -Expect Undone</automated>
    <human-check>On the final reloaded LSP, first re-run Phu and Net as No previews and inspect their actual results. Run Khoa on the observed frozen dependent xref-only case, choose No, and check -Case Khoa -Expect No; do not unlock/thaw it. If a genuinely existing local locked-layer object is separately approved, check its narrow Deleted/Undone path and restored Lock state as well. Then preview Lytrinh across all ModelSpace on approved station layers, inspecting the unrelated Km8 extent as well as Km30. Choose No and verify no changes. Select a narrow existing station/tick group with a simple removable non-100 m label, a retained hundred and nearby ambiguous/control labels; independently inspect associations and protected ticks. Check Esc, approve only the reviewed removable handles, check -Case Lytrinh -Expect Deleted, then one U and finish with the automated Lytrinh Undone check before starting another BDGON run. Do not claim full completion if the positive label/tick association or safety cleanup checks lack a real authorized case.</human-check>
  </verify>
  <done>Khoa's explicit local-lock path and Lytrinh's strict parsing, exact hundred retention, conservative native marker association, and unknown-label preservation are reachable from BDGON. The actual dependent frozen Khoa case produces zero without state changes; unavailable positive Khoa lock-restoration and cancellation-after-mutation cases remain explicitly unverified. Final static/native checks and human observations identify the DWG, handles, layers, counts, confirmed thresholds and any other unverified cases. Only the two authorized new files differ from the execution baseline; no drawing save or commit occurs.</done>
</task>

</tasks>

<threat_model>
## Trust Boundaries

| Boundary | Description |
|---|---|
| Operator scope/samples -> candidate set | Whole ModelSpace is available, but exact-layer/object selection and protections determine eligibility. |
| Drawing names/text/geometry -> classification | Bound prefixes, reused block names, legacy text, native failures and partial curve matches are untrusted evidence. |
| Highlighted preview -> erasure | Only fresh explicit approval for the reviewed live handles grants deletion authority. |
| Command/error -> host Undo and layer state | The run owns only its group and temporary unlocks, not pre-existing work or reference definitions. |

## STRIDE Threat Register

ASVS L1, blocking at HIGH: every high-severity mitigation below must exist before any approved deletion; failed or unverified safety checks prevent an unrestricted completion claim.

| Threat ID | Category | Component | Severity | Disposition | Mitigation Plan |
|---|---|---|---|---|---|
| T-261106-uxj-01 | Tampering | Shared preview/erase path | high | mitigate | D-02/D-03: exact ModelSpace scope, explicit layer/object approval, protected-set veto, transient preview, default No, fresh live-handle revalidation, actual readback. |
| T-261106-uxj-02 | Tampering | Reference/structural protection and Phu layer suggestions | high | mitigate | D-07/D-08: reject reference owners/definitions/dependent layers; leaf-only suggestions and accepted exact names; protect structural indicators and user picks; individually resolve shared-layer annotations. |
| T-261106-uxj-03 | Tampering | Net comparison and station/tick association | high | mitigate | D-04/D-06: small confirmed gap, same-layer bidirectional full coverage and retained witnesses; strict text grammar, exact hundred checks, unique tick pairing and nearby kept-label veto. No guessed axis or destructive name heuristic. |
| T-261106-uxj-04 | Tampering | Undo, Esc and temporary unlocking | high | mitigate | D-05/D-08: refuse foreign/open/disabled Undo state; own one group; unlock only approved local layers after Yes; restore locks/current layer/error handler; rollback only owned edits and read back restoration. |
| T-261106-uxj-05 | Repudiation | Cleanup result reporting | medium | mitigate | D-09: record actual document identity/handles, original and final state, approval/deletion counts and unresolved cases; native verification cannot turn zero work into a positive PASS. |
| T-261106-uxj-SC | Tampering | Dependency installation | high | mitigate | No npm/pip/cargo installs are planned. Use installed AutoCAD, AutoLISP/COM and Windows PowerShell only; adding packages requires separate legitimacy review and authorization. |
</threat_model>

<verification>
1. Commands run from the checkout root; every authored repository path is root-relative. Verify live branch/status and hash existing tracked source/instruction files at execution start, then compare at the end. Run scoped diff checks for the new files and inspect untracked-file diffs; no pre-existing user changes may be staged, reformatted or reverted. New LSP must have strict UTF-8, exactly one BOM, CRLF and balanced forms.
2. The actual native script is created in Task 1; there is no pre-existing pytest command to inherit. Its baseline is missing deliverables, not an already-passing source-token gate. For each live case run the adapter immediately after the matching real BDGON interaction, with No/Deleted/Undone/Esc as appropriate. A report generated solely from classifier expectations is not acceptance: inspect the highlighted sources and actual desktop result independently.
3. Re-read active FullName, idle state, INSUNITS, CLAYER, DBMOD and UNDOCTL before desktop work. Use the user's whole-ModelSpace scope for previews, but Chon for destructive smoke checks on narrowly approved existing handles. Never auto-save; do not close/cancel another command/group. Existing dirty drawing state is preserved rather than treated as a clean test drawing.
4. Native matrix: Phu exact-leaf versus prefix-only layers, shared-layer annotations/protected structures, Khoa dependent/frozen zero case and any genuinely available approved local case, Net actual nearby pair versus retained controls with no centerline, and Lytrinh actual hundred/non-hundred/unknown labels and tick ambiguity. Record which cases really existed; never create test geometry to fill gaps.
5. For approved positive runs read back exact erased handles and all retained ModelSpace snapshots, layer flags and current layer, then one U restores the original handles/data. No/Esc before approval must preserve all database state; cancellation after mutation requires owned rollback and remains unverified unless actually exercised. Native failures, missing cases or incomplete desktop access are reported explicitly, using Chưa xác minh trực tiếp trên AutoCAD for blocked direct verification.
6. Re-run graph impact on symbols before edits. No commit is authorized; do not invoke commit automation. If a commit is requested in a separate later task, GitNexus detect-changes must first run on the correct checkout and must not be partial/truncated.
</verification>

## Multi-source coverage audit

| Source | ID | Item | Coverage |
|---|---|---|---|
| GOAL | Quick task | Independent plan cleanup for Google Maps; four safe cleanup modes, not an exporter | Tasks 1–3 |
| GOAL | Existing ROADMAP Phase 1 | H566 low-line traversal repair | Excluded: different phase; no H566 changes or completion claims |
| REQ | SAFE-02, SAFE-03 | Shared current-layer preservation and owned one-U invariant | Task 1 common commit/cleanup path; Tasks 2–3 native regression |
| REQ | LOW-01, LOW-02, SAFE-01, TEST-01 | H566-specific traversal, source preservation and low-line regression | Excluded: not assigned to this independent quick task; do not mark complete |
| RESEARCH | Supplied read-only survey; no RESEARCH.md | Real desktop attachment, metre units, disparate station extents, mixed/bound layers, reference-only lock case, reused annotation blocks | Tasks 1–3 and verification matrix |
| CONTEXT | D-01, D-02, D-03 | Independent command, all ModelSpace, exact choices and confirmation | Task 1 |
| CONTEXT | D-04 (latest replacement) | No tim; native nearby full-length same-layer thinning with configurable default 1 m gap | Task 2 |
| CONTEXT | D-05 | Explicit local locked-layer content with restored locks and a reference-only zero case | Task 3 using Task 1's commit gate |
| CONTEXT | D-07, D-08 | Leaf-only suggestions, structural/reference safety, owned Undo | Task 1, shared by all expansions |
| CONTEXT | D-06 | Strict hundred-station cleanup and conservative ticks | Task 3 |
| CONTEXT | D-09 | Static then real desktop evidence, no simulated test substitute | Tasks 1–3 |

No deferred feature is implemented. No required quick-task item is omitted; source items scoped to H566 remain outside this plan.

<success_criteria>
- One standalone BDGON command offers the four requested modes with no H566 load or source edits.
- Whole-ModelSpace previews honor the latest scope; Net never asks for a centerline and never deletes the last retained representative.
- Exact approved layers/objects, explicit protections, default-No confirmation, strict station parsing, leaf-only Phu suggestions and reference/structural vetoes govern all erasures.
- Only reviewed whole native entities are erased; no save, definition edits, source reshaping or unowned Undo manipulation occurs.
- Static validation and actual desktop deletion/readback/one-U evidence are reported separately. Unavailable positive/safety cases remain visibly open rather than being called PASS.
- No commit, branch switch, settings/instruction edits, or unrelated file changes occur.
</success_criteria>

<output>
Return the implementation status and actual native evidence directly to the parent: document FullName, approved handle lists, modes/options, preview/deleted/restored counts, protected/unknown examples, lock/current-layer/Undo readback, and exact unverified checks. Do not run git commit, save the DWG, or silently dispatch further work. The planner's only output file is this PLAN.md.
</output>
