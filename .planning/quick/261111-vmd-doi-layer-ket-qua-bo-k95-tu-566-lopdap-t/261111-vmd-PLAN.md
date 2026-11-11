---
phase: quick-261111-vmd
plan: "01"
type: execute
wave: 1
depends_on: []
files_modified:
  - src/utils/entities.lsp
  - src/functions/geometry-boundary.lsp
  - src/functions/dap-trace.lsp
  - src/actions/boundary.lsp
  - src/functions/boundary-records.lsp
  - README.md
autonomous: true
requirements: [QUICK-261111-vmd]
estimate:
  tokens: 10000
  raw_tokens: 10000
  tasks: 2
  confidence: low
must_haves:
  truths:
    - New Bo K95 output uses H566_K95 with ACI 3 through the existing H566/DCL route.
    - Job creation, output recognition/exclusion, timing and rerun suppression consistently use the new target; geometry and other operations are unchanged.
    - Sources and existing old-layer results remain untouched; desktop acceptance belongs to the parent and remains pending until actually run.
    - README documents the new output name, and executor changes remain unstaged and uncommitted.
  artifacts:
    - {path: src/utils/entities.lsp, provides: H566_K95 ACI 3 mapping}
    - {path: src/functions/geometry-boundary.lsp, provides: Matching native boundary timing guards}
    - {path: src/functions/dap-trace.lsp, provides: Matching job target and reserved-output exclusions}
    - {path: src/actions/boundary.lsp, provides: Matching DAP output-layer selection}
    - {path: src/functions/boundary-records.lsp, provides: Matching output recognition/exclusion}
    - {path: README.md, provides: Current output-layer documentation}
  key_links:
    - {from: src/actions/boundary.lsp, to: src/functions/dap-trace.lsp, via: DAP output layer and generated job target agree}
    - {from: src/utils/entities.lsp, to: src/functions/dap-trace.lsp, via: cp-mat-aci keeps new results green}
    - {from: src/functions/boundary-records.lsp, to: src/actions/boundary.lsp, via: Existing output readback and rerun recognition use the new target}
---

<objective>
Đổi layer kết quả Bo K95 từ 566_LOPDAP sang H566_K95 và đồng bộ các tham chiếu hiện hành. QUICK-261111-vmd is this request's local requirement, not a new ROADMAP phase.
Only change layer-name data and README. No algorithm, DCL, manifest, public-command, compatibility or DWG migration changes.
</objective>

<execution_context>
@~/.claude/gsd-core/workflows/execute-plan.md
@~/.claude/gsd-core/templates/summary.md
Override execution defaults: no staging or commits, no worktrees/clones, no executor-driven AutoCAD interaction. The parent owns desktop verification and any later authorized commit.
</execution_context>

<context>
@CLAUDE.md
@.claude/CLAUDE.md
@.planning/STATE.md
Existing checkout only; workflow.use_worktrees=false and isolation=none. No research, test scaffolding or optional workflow expansion.
Baseline supplied and confirmed for literals: master at b548ee4; eight old-name occurrences across the five LSP files, one in README, zero new-name occurrences in src. Graph queries previously returned empty/stale data and cannot establish AutoLISP callers.
</context>

<tasks>

<task type="tracer">
  <name>Task 1: Rename the complete existing Bo K95 output path</name>
  <files>src/utils/entities.lsp, src/functions/geometry-boundary.lsp, src/functions/dap-trace.lsp, src/actions/boundary.lsp, src/functions/boundary-records.lsp</files>
  <precondition>HEAD remains b548ee4 and target files have no intervening edits; otherwise return to the parent rather than overwrite concurrent work.</precondition>
  <action>
Before editing, refresh the CLI index with node .gitnexus/run.cjs analyze --index-only. Run node .gitnexus/run.cjs impact "TARGET" --direction upstream --repo . for each listed file and its changed functions: cp-mat-aci, cp-bo-try, cp-dap-trace-bucket-job, cp-dap-trace-jobs, cp-cpdg-trace-jobs, cp-bo-run and cp-wall-drop. Report callers, processes and risk; warn before HIGH/CRITICAL edits. Record UNKNOWN or unsupported targets honestly and confirm callers and literal references by text search; an empty Lisp graph is not proof of safety.
Replace only the eight exact old output-layer string occurrences with H566_K95: entities:160 (ACI 3), geometry-boundary:346/348 (timing), dap-trace:170/183/428 (job and reserved-output lists), boundary:43 (DAP target), boundary-records:71 (output exclusion). This is a string/data rename, not a symbol rename; preserve function names and all existing geometry, ownership, readback, CPDG/K98 and rerun logic. Preserve exactly one UTF-8 BOM and CRLF by byte-preserving edits. Do not rename layers/entities in an open DWG, migrate old outputs, add aliases, or edit instruction files, historical planning artifacts or prohibited test scripts.
  </action>
  <verify>
    <automated>python -I -c "from pathlib import Path; import subprocess; fs=['src/utils/entities.lsp','src/functions/geometry-boundary.lsp','src/functions/dap-trace.lsp','src/actions/boundary.lsp','src/functions/boundary-records.lsp']; assert all(Path(p).read_bytes()==subprocess.check_output(['git','show','HEAD:'+p]).replace(b'566_LOPDAP',b'H566_K95') for p in fs)" && git diff --check -- src/utils/entities.lsp src/functions/geometry-boundary.lsp src/functions/dap-trace.lsp src/actions/boundary.lsp src/functions/boundary-records.lsp</automated>
    Exact-replacement gate baseline: false before implementation; old-name counts by listed file are 1/2/3/1/1. Exact byte substitution preserves source delimiters, BOM and newline bytes; inspect the diff as the quick syntax/format check.
    <human-check>Parent-only end-to-end acceptance is specified below; the executor must not run it or infer a native PASS from this static check.</human-check>
  </verify>
  <done>All eight runtime references use H566_K95, ACI remains 3, and the diff contains only those string substitutions. Code is ready for parent-owned desktop acceptance, not declared natively verified.</done>
</task>

<task type="auto">
  <name>Task 2: Synchronize README and hand off without committing</name>
  <files>README.md</files>
  <action>
After Task 1, update the current Bo K95 output-name reference in README:131 to H566_K95, retaining its ACI 3, closed-ring, source-preservation and rerun statements. Leave historical records and generated instruction/codebase snapshots unchanged. Inspect the complete six-file diff and confirm no unrelated changes, added test files or dependencies. Return an executor summary marked pending-native with actual static results, graph limitations and the parent acceptance checklist. Do not stage, commit, alter STATE/ROADMAP/configuration or drive AutoCAD. Before any later parent-authorized commit, the parent must run node .gitnexus/run.cjs detect-changes --scope all --repo .; partial/truncated results require another check, and empty AutoLISP coverage must not be represented as resolved.
  </action>
  <verify>
    <automated>git diff --check -- README.md && git diff --stat && git status --short && git diff --cached --quiet</automated>
    <human-check>Inspect the README diff: its one old output-name reference is replaced and the documented safety/ACI behavior remains intact.</human-check>
  </verify>
  <done>README matches runtime naming. Only the six intended implementation/documentation files plus quick workflow artifacts are changed; nothing is staged or committed. Summary explicitly says “Chưa xác minh trực tiếp trên AutoCAD” until the parent supplies real-run evidence.</done>
</task>

</tasks>

<threat_model>
Trust boundaries: output-name constants to live drawing entities; parent desktop driver to the authorized drawing/section.

| Threat ID | Category | Component | Severity | Disposition | Mitigation Plan |
|-----------|----------|-----------|----------|-------------|-----------------|
| T-261111-vmd-01 | Tampering | Result target and drawing ownership | medium | mitigate | Exact string-only diff; preserve existing ownership logic; parent verifies unchanged sources/old results and new-target rerun suppression. |
| T-261111-vmd-SC | Tampering | Package installation | low | accept | No packages or installation tasks; use the existing CLI launcher only. |
</threat_model>

<verification>
Parent-owned desktop gate, after receiving the uncommitted code: use the existing real COM/UI driver C:/Users/ngleh/AppData/Local/Temp/h566-k95-desktop-control-20261111.ps1, not a simulated runtime. Permission for this exact reload/test is already granted; recheck idle state, drawing identity and scope rather than request broad new permission.

DWG: D:/projects/kcs-tool/workspaces/4. tra_linh/TNTK-DDTL/08_DTL_VNR_B=22m_Km121+000-Km123+861_V4(Chinh DD CT).dwg. Cọc 1, KM121+015.51; corners (423440,2526088)–(423515,2526120).

Reload the edited entry/modules and operate Bo K95 through the actual H566 DCL. Snapshot sources and existing old-layer results first. Expected new output: two closed rings on H566_K95, ACI 3, areas 35.7982359487 and 55.9161613311 m² (total 91.7143972798), compared with the prior measured baseline. Read back geometry/layer/color and prove all 4910 source snapshot records and old results unchanged. Run again through H566/DCL and prove no additional H566_K95 entities. Verify CLAYER restoration and closure of only the run-owned Undo group; never close another operation's group. Parent may clean only this test's proven-owned new entities if needed. Never rename/delete old results, modify sources, or save the DWG.

No mock/stub/fake runtime, synthetic geometry fixture, offline geometry port or Core Console substitute. These expected values are not evidence of a new PASS. If the desktop run is blocked, retain pending-native and report “Chưa xác minh trực tiếp trên AutoCAD” with the actual blocker.
</verification>

## Source coverage audit
| Source | Scope | Coverage |
|--------|-------|----------|
| GOAL | User quick request: rename Bo K95 output and related references | Tasks 1–2 |
| REQ | New target, ACI 3, consistent references and rerun behavior | Task 1; parent desktop gate |
| RESEARCH | Not requested; no research artifact applies | N/A |
| CONTEXT | Provided scope/safety decisions, format, no migration/mocks/commits, parent-owned native test | Tasks 1–2; desktop gate |

<success_criteria>
Executor delivery: exact eight runtime substitutions, synchronized README, static check results and uncommitted pending-native handoff. Final behavior acceptance requires the parent's actual desktop evidence; static results alone do not complete native acceptance.
</success_criteria>

<output>
Executor creates .planning/quick/261111-vmd-doi-layer-ket-qua-bo-k95-tu-566-lopdap-t/261111-vmd-SUMMARY.md marked pending-native and returns control to the parent. No staging or commits. Planner creates only this PLAN.md.
</output>
