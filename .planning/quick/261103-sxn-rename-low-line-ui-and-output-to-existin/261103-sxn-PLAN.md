---
phase: quick-261103-sxn
plan: "01"
type: execute
wave: 1
depends_on: []
files_modified:
  - src/screens/main.lsp
  - src/hoang_566.dcl
  - src/screens/pld.lsp
  - src/actions/danhcap.lsp
  - src/functions/lowline-run.lsp
  - src/inputs/keys.lsp
  - src/screens/snapshot.lsp
  - scripts/check_finish_line.py
  - scripts/check_drawing_inputs.py
  - scripts/check_legacy_source.py
autonomous: true
requirements: [LOW-01, LOW-02, SAFE-01, SAFE-02, SAFE-03, TEST-01]
estimate: {tokens: 14000, raw_tokens: 14000, tasks: 1, confidence: low}
must_haves:
  truths:
    - Both input and button display Đường hiện trạng; new output targets exactly H566_duonghientrang with green ACI 3.
    - Existing CCW geometry, Đường hoàn thiện, drawing sources, current-layer restoration and Undo ownership remain unchanged.
    - Valid old saved/live selections migrate without losing unrelated settings; a present canonical snapshot entry wins even when nil.
  artifacts: [src/screens/main.lsp, src/hoang_566.dcl, src/screens/pld.lsp, src/actions/danhcap.lsp, src/functions/lowline-run.lsp, src/inputs/keys.lsp, src/screens/snapshot.lsp, scripts/check_finish_line.py, scripts/check_drawing_inputs.py, scripts/check_legacy_source.py]
  key_links: ["f_noinet callback → tb-noi-lab → canonical GUI key", "op_danhcap → existing shared action → H566_duonghientrang", "validated legacy snapshot → canonical key only when absent"]
---
<objective>
Rename Nối nét thấp to Đường hiện trạng throughout its active UI/key/output path, preserving saved selections and all existing drawing behavior.
</objective>
<execution_context>
@~/.claude/gsd-core/workflows/execute-plan.md
</execution_context>
<context>
@.planning/STATE.md
@CLAUDE.md
@.claude/CLAUDE.md
Planning only: do not execute this task now. Supplied clean base is d3915d32db8a6caa8becaefd1a2565096d568e36; use sequential base fallback because origin/HEAD is unresolved. All commands below run from the repository root. No source/STATE edits, tests, research, subagents or git mutation during this planning invocation.
</context>
<tasks>
<task type="tracer" tdd="true">
  <name>Rename the existing path and preserve legacy selections end to end</name>
  <files>src/screens/main.lsp, src/hoang_566.dcl, src/screens/pld.lsp, src/actions/danhcap.lsp, src/functions/lowline-run.lsp, src/inputs/keys.lsp, src/screens/snapshot.lsp, scripts/check_finish_line.py, scripts/check_drawing_inputs.py, scripts/check_legacy_source.py</files>
  <behavior>Existing native assertions must cover both renamed titles/key and exact new output/ACI 3; valid old-snapshot migration preserving unrelated settings; canonical value and explicit nil winning in either entry order; malformed legacy-alias rejection; live gui-seed alias migration. Existing CCW and finish-line checks remain intact.</behavior>
  <action>
Before source edits, run upstream GitNexus impact for each touched function/file using node .gitnexus/run.cjs impact TARGET --direction upstream --repo .; report risk, callers and resolved processes. Supplied tb-noi-lab lookup was not found: treat risk as UNKNOWN with no resolved processes, confirm textual callers/references before proceeding, and warn on HIGH/CRITICAL rather than claiming an all-clear.
Locate only relevant old label/layer expectations in the three listed existing checkers; update those and add the smallest native assertions above to check_finish_line.py before implementation. Reuse its existing harness/dependencies; the supplied prior native baseline is 42 passed.
At main.lsp:61-62 change only tb-noi-lab's returned key to escaped Đường hiện trạng; keep its symbol. At hoang_566.dcl:161/240 update the input/button titles to Đường hiện trạng without changing f_noinet or op_danhcap. At pld.lsp:5 make the callback evaluate (tb-noi-lab) instead of embedding the former label; retain the existing helper-based fill path.
At danhcap.lsp:14 change the shared action's output to exactly H566_duonghientrang, retaining ACI 3 and existing ByLayer behavior; at lowline-run.lsp:338 give tb-red-poly the same target. Do not rename symbols or touch the shared CCW traversal, tolerances or Đường hoàn thiện specification/output.
At keys.lsp:28 add the escaped previous Nối nét thấp key to gui-seed's existing alias-fold loop, reusing gui-lay-add and old-association removal for hot-reload selection migration.
At snapshot.lsp:102-109 accept the old key only under the same nil/multi-layer validation as the canonical key; keep duplicate/type/unknown-key rejection and data-only read, without changing snapshot version. At :149-154 map a valid old key to (tb-noi-lab) only when (assoc (tb-noi-lab) res) is absent from the original validated snapshot. Presence, not value truthiness, decides precedence: canonical nil means cleared and must win in either order. Preserve every other existing settings reader; never discard an otherwise valid older snapshot just because of this rename.
Keep exactly one UTF-8 BOM and CRLF in every edited runtime LSP/DCL; use legacy-compatible ASCII Unicode escape literals. Do not rename pre-existing drawing entities/layer-table records, purge historical names from docs/planning, add modules/public c: commands/dependencies, or refactor algorithms/lifecycle. No STATE edits or git mutation are part of this task.
  </action>
  <verify><automated>python -B scripts/check_finish_line.py --native &amp;&amp; python -B scripts/check_drawing_inputs.py &amp;&amp; python -B scripts/check_legacy_source.py &amp;&amp; git diff --check</automated><human-check>In AutoCAD confirm the two titles and migrated layer selection, new green H566_duonghientrang output, unchanged Đường hoàn thiện/CCW result, preserved sources/current layer and one-U Undo. Report host checks separately; automated results do not establish GUI/DWG acceptance.</human-check></verify>
  <done>Rename and migration assertions plus existing regressions pass; only the ten listed files change, source encoding is preserved, existing drawing records remain untouched, and pending AutoCAD checks are identified honestly.</done>
</task>
</tasks>
<threat_model>ASVS 1; block high. T-sxn-01 Tampering/high/mitigate: saved snapshot remains validated data only, including legacy aliases; no evaluation or weakened validation.
T-sxn-02 Tampering/high/mitigate: drawing sources/existing entities/layer names remain untouched; only new output target changes. T-sxn-SC Tampering/high/mitigate: no package installs.</threat_model>
<verification>Execute only the existing commands above when implementing; inspect the scoped diff for encoding, fixed IDs, unchanged ACI 3/CCW/finish-line behavior and no unrelated edits.</verification>
<success_criteria>Both visible titles and canonical key are Đường hiện trạng; new output is H566_duonghientrang/ACI 3; validated migration preserves settings and explicit clears; existing geometry and drawing safety contracts are unchanged.</success_criteria>
<source_audit>GOAL: user rename outcome covered by task 1; REQ: listed LOW/SAFE invariants and TEST-01 preserved by task 1; RESEARCH: not applicable to this quick task; CONTEXT: all supplied rename/migration/format/scope decisions covered by task 1. No new integration, identity-model generalization or database schema work is introduced.</source_audit>
<output>
Deliver the scoped implementation and verification results to the caller; no source changes are made by this planning invocation.
</output>
