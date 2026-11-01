---
phase: quick-261101-pmx
plan: "01"
type: execute
wave: 1
depends_on: []
autonomous: true
requirements: [LOW-02, SAFE-01, SAFE-02, SAFE-03, TEST-01]
files_modified:
  - src/functions/dap-trace.lsp
  - scripts/check_k95_anchor.ps1
  - README.md
  - .planning/STATE.md
estimate:
  tokens: 18000
  raw_tokens: 18000
  tasks: 2
  confidence: low
must_haves:
  truths:
    - Cọc 53 Km35+519.98 emits the requested left-shoulder ring and excludes the reported unwanted far-upper-left outline under source-derived qualification.
    - Right-side, H5, canonical, order/reversal and legitimate endpoint-only controls retain their verified behavior.
    - Original drawing sources and session state remain unchanged; public GUI/rerun/one-U acceptance remains explicitly pending until tested on an authorized disposable copy.
  artifacts:
    - path: scripts/check_k95_anchor.ps1
      provides: One native production-AutoLISP regression runner for both current reports and existing controls
  key_links:
    - from: cp-dap-trace-bucket-job
      to: cp-dap-trace-pick
      via: Qualified first-layer components and selected walks
    - from: cp-dap-trace-pick
      to: cp-dap-trace-walk
      via: Actual source edges with explicit closure provenance
---

<objective>
Fix both Bo K95 reports at Cọc 53, without regressing the prior H5 repair. Baseline: 7aabc6bd55c61a2624177b920e576a594a74e10c; branch: fix/noi-net-thap. This is a quick task, not completion of roadmap Phase 1.
Native evidence confirms selector precedence as the cause. Edit only cp-dap-trace-pick in src/functions/dap-trace.lsp, add one exact synthetic fixture to the existing runner, and make tiny README/state contract corrections. Actual C53/H5 checks stay in the parent's existing temporary probes. No walker, bucket, lifecycle or geometry changes. Planning itself makes no source edits, native calls or commits.
</objective>

<context>
@CLAUDE.md
@.claude/CLAUDE.md
@.planning/STATE.md
@src/functions/dap-trace.lsp
@src/functions/dap-topology.lsp
@scripts/check_k95_anchor.ps1
@screenshots/3.png
@screenshots/4.png

Parent-confirmed read-only native evidence: C53 registration circle 296BDD7; centre (439245.7542094477, 2443082.876302866); 18 sources, 122 atoms. Left component 256F622 has 13 anchors. Its canonical generated endpoint closure has signed area -2.60542 and centre-relative bounds x[-55.9,-46.2], y[17.5,18.2], matching existing false output 296C681. A later anchor in the SAME component source-closes the desired 9-vertex shoulder ring, area -0.0707347, bounds x[-10.13,-9.43], y[-0.408,-0.212]. Right component 256F623 source-closes a 37-vertex ring, area -22.2359, matching 296C682. These measurements identify evidence, not selection thresholds. No further native investigation is needed.
Graph-first result: parent's query was empty with an FTS warning; selector context was not found; upstream impact for pick, bucket-job and walk returned UNKNOWN, not low risk. Targeted source search confirms walk ← pick ← bucket-job ← trace-jobs, and anchor-components ← bucket-job; the existing runner directly calls pick/anchor-components. No resolvable graph processes; confirm any newly affected symbol's callers before editing.
</context>

<tasks>
<task type="tracer" tdd="true">
  <name>1. Reproduce both section-53 failures natively and fix only the proven selection cause</name>
  <files>scripts/check_k95_anchor.ps1, src/functions/dap-trace.lsp</files>
  <precondition>The existing runner has an idle native AutoLISP host; its new fixture uses synthetic data only and requires no particular DWG or live source handles.</precondition>
  <behavior>
    - A canonical generated closure cannot mask a later source-closed clockwise ring in the same first-layer component.
    - Only the initial canonical endpoint candidate may be retained as last resort, with its original anchor; generated retries remain ineligible.
    - Existing right, canonical, open-L endpoint-only, flat and reversed-order controls retain their results.
  </behavior>
  <action>
Add ONE exact synthetic fixture to the existing native runner; do not embed the 122-atom capture or introduce a live-DWG fixture dependency. Points: A=(0,0), B=(1,2), T=(2,0), C=(3,-1), D=(3,1), E=(5,1), F=(5,-1). First-layer L1 edges: A-B, B-T, A-C, C-D. L2 edges: D-E, E-F, F-C. Use production add-edge/node/anchor-components/pick helpers with distinct source-record tags. There is one first-layer component: canonical A→B→T yields a generated clockwise triangle, signed area -2; later C→D→E→F→C is the analytic source-closed clockwise square, signed area -4. The retry C→A→B→T is generated and must not win. Assert independently that returned output excludes the triangle and contains exactly the square with source-closed reason, nil closure and real used-edge provenance. The expected square is the explicit point list above, not computed by the candidate selector. Capture native RED against unchanged production for both unwanted-output and missing-ring assertions; distinguish assertion failure from host/load errors.
Before editing cp-dap-trace-pick, run node .gitnexus/run.cjs impact cp-dap-trace-pick --direction upstream --repo .; report callers/processes/risk, warn on HIGH/CRITICAL and resolve UNKNOWN through targeted caller searches. Change only this selector: save the first valid canonical clockwise endpoint candidate without returning it, then continue canonical anchor/direction order until the first valid source-closed clockwise walk is found. Return that ring with its own anchor. Only after all anchors fail to source-close, return the saved initial endpoint candidate with its original anchor. Never replace it with a generated retry; retain result shape and nil behavior. Run the same fixture GREEN, retaining open-L fallback. No bucket, walker, noding, lifecycle or geometry edits.
Do not use screenshot bounds, area ranking, arbitrary tolerance changes, fabricated bridges or retired Taluy/Đáy đắp roles. Preserve provenance, endpoint diagnostics, deduplication, APPLOAD, manifest, sole public H566 command and exactly one UTF-8 BOM/CRLF in changed LSP/DCL.
  </action>
  <verify>
    <automated>powershell.exe -NoProfile -Command 'Remove-Item Env:H566_EXPECT_DEMO -ErrorAction SilentlyContinue; ./scripts/check_k95_anchor.ps1'</automated>
  </verify>
  <done>The one synthetic fixture demonstrates genuine native production RED→GREEN for both assertions; all existing controls pass. Production diff is confined to cp-dap-trace-pick and preserves selected/fallback anchor provenance.</done>
</task>

<task type="auto" tdd="true">
  <name>2. Lock regressions, drawing guards and honest acceptance status</name>
  <files>README.md, .planning/STATE.md</files>
  <behavior>
    - Existing native controls and the one new fixture pass; separate actual C53/H5 source/job computations confirm both reported regions and unchanged right/H5 rings.
    - Missing/stale output, timeout, load failure, wrong active document or drawing/session changes remain failures under the existing runner/probe guards.
  </behavior>
  <action>
Reuse the existing runner unchanged except for task 1's fixture: preserve its unique temporary output, bounded wait, busy-host refusal and before/after document identity, Saved flag, entity count, CLAYER, OSMODE, CMDECHO, UNDOCTL, view and idle comparisons. Keep test globals local/restored. Do not build a generic source-snapshot/DBMOD harness or second committed harness. Never save, cancel host commands or repair a failed guard by issuing drawing commands.
Separately have the parent rerun its EXISTING temporary read-only C53/H5 probes against the changed production selector, with their existing before/after guards. Verify computed C53 jobs include the captured 9-vertex source-closed shoulder ring, exclude the old far-left generated ring, and preserve the 37-vertex right ring; verify actual H5 left/right remain correct. Use the existing captures/probes, not further source discovery or committed live-DWG fixtures. Record exact fresh results, checkout/source identity and evidence paths; runner synthetic PASS alone does not certify actual C53/H5. An expected-failure override certifies RED only; static/source-string/Python checks never certify native acceptance.
Make tiny corrections only to README's existing Bo K95 selection/testing contract and STATE: source-closed clockwise rings take precedence across real first-layer anchors, canonical endpoint closure remains last resort, and generated retries are rejected. Carry the same correction into normal quick execution notes; do not create new policy/research artifacts. Tell the user to Undo/remove preexisting bad output 296C681 manually before rerun; never delete/migrate it automatically. Original unsaved DWG remains computational/read-only. Public GUI generation, rerun deduplication, cancel/error restoration and one-U owned-Undo acceptance stay PENDING until tested through H566 on an authorized disposable copy.
Before any later user-authorized commit run node .gitnexus/run.cjs detect-changes --scope all --repo .; partial/truncated output is not clean. Unsupported AutoLISP remains a stated coverage limit requiring targeted diff/caller review. No commits in this plan-only delivery. Leave screenshots/2.png, screenshots/3.png and screenshots/4.png untracked; no unrelated edits.
  </action>
  <verify>
    <automated>powershell.exe -NoProfile -Command 'Remove-Item Env:H566_EXPECT_DEMO -ErrorAction SilentlyContinue; ./scripts/check_k95_anchor.ps1'</automated>
    <human-check>On an authorized disposable DWG only: public H566 → Bo K95 at section 53 and H5; inspect both current reports/right output, rerun, cancel/error restoration and one-U ownership. Otherwise report PENDING.</human-check>
  </verify>
  <done>The existing runner reports native GREEN for the one new fixture and existing controls; separate existing temporary probes verify actual C53/H5 computed jobs with unchanged guards. Tiny README/state corrections distinguish these checks from pending GUI/Undo acceptance, prohibit automatic old-output cleanup and leave screenshots untracked.</done>
</task>
</tasks>

<threat_model>
ASVS level 1; block unresolved high/critical threats. Boundaries: drawing/source data → geometry jobs; PowerShell → active AutoCAD document; native result → acceptance claim.
| ID | STRIDE | Severity | Disposition | Mitigation |
|---|---|---|---|---|
| T-pmx-01 | Tampering | high | mitigate | Task 2 reuses existing runner/probe drawing/session guards; no original-DWG mutations/save or automatic deletion of 296C681; public/Undo tests only on an authorized disposable copy. |
| T-pmx-02 | Spoofing/Repudiation | high | mitigate | Tasks 1–2 fresh production-native RED/GREEN, independent source-chain oracles, intended-checkout/document checks; overrides/static checks cannot certify PASS. |
| T-pmx-03 | Denial of service | medium | mitigate | Reuse bounded wait/idle refusal; station-scoped ssget; never force cancellation. |
| T-pmx-SC | Tampering | high | mitigate | No package installs or new dependencies authorized. |
</threat_model>

<verification>
Policy settled by parent's native trace: same-component canonical generated closure preempts a later real shoulder ring. Source-closed clockwise walks take precedence over the saved initial canonical endpoint candidate; generated retry candidates remain ineligible. Verify C53 shoulder inclusion/false-job exclusion, unchanged 37-vertex right ring, actual H5, ordering/reversal and open-L fallback. No component-filtering policy or additional native investigation is needed. Preexisting 296C681 is preserved for manual user cleanup, not confused with newly computed jobs.
Registry order applied: API detector returned detected:false; assumption-delta scan returned skipped:phase_unresolved (no negative verdict); no ORM/schema paths apply; ASVS1/block-high security is above. No API/schema artifacts or policy invented.
Source audit: GOAL—both quick reports → task 1; REQ—LOW-02/SAFE-01/SAFE-02/SAFE-03/TEST-01 safeguards → tasks 1–2, without claiming phase completion; RESEARCH—no artifact, parent-confirmed native capture/selector policy → task 1; CONTEXT—inline correction, H5/controls, manual old-output cleanup, safety, format, scope and evidence limits → tasks 1–2. Original LOW-01 low-line work is outside this Bo K95 quick task. No deferred roles restored.
</verification>

<success_criteria>
Native production RED→GREEN demonstrates both fixes and preserved controls. Every edited source file has native justification; the single runner fails closed on invalid evidence or drawing changes. GUI/Undo completion is never inferred from computational PASS.
</success_criteria>

<output>
Return actual changed paths, source-backed policy decision, native RED/GREEN evidence and explicit remaining GUI/Undo checks to the quick orchestrator. This delivery creates only this PLAN; no source edits or commits.
</output>
