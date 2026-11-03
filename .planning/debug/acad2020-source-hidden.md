---
status: awaiting_human_verify
trigger: |
  khi tôi chạy autolisp trên acad 2020, thì bị lỗi này

  Command: H566
  Chá»n máº«u LÃ½ trÃ¬nh:
  Nguon dang an (layer: TK-ADS-9407-Lý trình tr?c ngang). Hay LAYON/THAW truoc khi chon mau.
  Há»§y chá»n. Giá»¯ nguyÃªn.
  Chá»n máº«u DÃ³ng TK:
  Nguon dang an (layer: TK-ADS-9405-Ð.dóng tr?c ngang). Hay LAYON/THAW truoc khi chon mau.
  Há»§y chá»n. Giá»¯ nguyÃªn.

  trong khi tôi đã layon all layers

  dùng gsd fix cho tôi
created: 2026-11-03
updated: 2026-11-03
---

## Current Focus

hypothesis: h566-read code 8 obtains a COM layer name with unsupported characters replaced by '?', which cannot resolve the native LAYER table key on legacy hosts. Native DXF preserves unsupported characters as ASCII backslash-U-plus escapes instead of losing their identity.
test: The one-line reader fix passes 14 native/stubbed checks in each of LISPSYS=1 and LISPSYS=0. HEAD passes Unicode mode but fails 7 checks in legacy mode. Actual AutoCAD 2020/user drawing confirmation remains pending.
expecting: Re-picking Lý trình and Dóng TK on visible, thawed layers succeeds, while off/frozen/invisible sources and locked edit destinations remain refused.
next_action: User reloads the normal entry with APPLOAD and re-picks both samples on AutoCAD 2020; investigate actual entity flags if refusal persists.

## Symptoms

expected: H566 accepts visible Lý trình and Dóng TK samples without changing layers or source geometry.
actual: Both picks are rejected as hidden despite the user having run LAYON all layers.
errors: "Nguon dang an ... Hay LAYON/THAW truoc khi chon mau." Layer names contain '?' and UTF-8 prompt strings display as mojibake.
timeline: Unknown; host explicitly AutoCAD 2020.
reproduction: APPLOAD normal entry; run H566; select Lý trình or Dóng TK sample after LAYON.

## Constraints

- GSD find-and-fix requested; no commit/push authorization.
- Graph first, upstream impact before editing; UNKNOWN requires textual caller confirmation.
- Small root-cause fix, no weakened validation, new public command, module change, or layer-state mutation.
- Source LSP/DCL retain UTF-8, one BOM and CRLF.
- User's active DWG must not be modified/saved. Disposable isolated scratch drawings are used for tests only.
- Native legacy simulation is not actual AutoCAD 2020 or user-drawing UAT.

## Eliminated

- hypothesis: Search the layer table with tblnext for the same lossy '?' name as vla-get-Layer.
  evidence: A fresh isolated AutoCAD 2025 console restarted into LISPSYS=0 returns native entget code 8 as raw character codes ending in 92,85,43,49,69,65,53 (backslash-U-plus-1EA5), not '?'. tblsearch of that native name succeeds. A table walk comparing it to '?' cannot repair the name. All intermediate resolver helpers and six sibling-file routing changes were removed; they are NOT in the final diff.
- hypothesis: A visible layer may be accepted by choosing the first lossy-name match.
  evidence: Different Unicode names can collapse to the same COM name. Native keys remain distinct; the final fix never guesses/matches lossy names at all.
- hypothesis: Source drawing layer names need renaming or the visibility guard needs bypassing.
  evidence: Native DXF keys round-trip through tblsearch and ssget in both tested engines. All original frozen/off/invisible/locked guards are unchanged.

## Evidence

- Source trace: station sample pick -> cpg-pick -> cp-gui-lay-of (src/screens/snapshot.lsp:217) -> cp-source-visible-p -> cp-lay-visible-p; then cp-lay-bad. Both gates consume layer names obtained from h566-read code 8. A missing tblsearch record is treated as hidden/bad.
- User evidence: the reported layer names include '?' while prompt text is UTF-8 interpreted by a legacy string engine. This is consistent with lossy COM layer conversion; actual vla-get-Layer/Visible values on the user's 2020 host have not been measured independently.
- Graph: query has no matching processes; context/impact h566-read return target not found, risk UNKNOWN. The index does not model these AutoLISP defuns. All code-8 callers were therefore inspected textually, not treated as unused. Consumers use native tblsearch/ssget/entmake or compare native layer keys. Display/report paths show the native representation on legacy hosts. The only vla-put-Layer helper, h566-retag, receives ASCII output-layer names, never these source keys.
- Actual native API probe: isolated accoreconsole 2025, LISPSYS=0 after restart. A scratch Unicode layer's native key preserves its backslash-U-plus escape and resolves with tblsearch. Core Console lacks ActiveX, so it cannot directly measure vla-get-Layer. Evidence: C:/Users/ngleh/AppData/Local/Temp/h566-legacy-probe-fwvg85a9/probe.log (UTF-16LE).
- Final source change: src/utils/entities.lsp:73-75 replaces vla-get-Layer with (cdr (assoc 8 (entget en))) inside the existing adapter only. Two comments explain why. All other runtime files are identical to HEAD.
- Native regression: scripts/check_layer_lookup_legacy.py --native runs actual h566-read, cp-source-visible-p, cp-lay-visible-p and cp-lay-bad in unique isolated console profiles. Only object access and COM property getters are stubbed because Core Console has no ActiveX; the legacy COM getter simulates the user's '?' name. Entity/table/selection APIs are native. Test geometry is disposable; nothing connects to the user's active drawing.
- Fixture correction: an initial test used adjacent upper/lower Unicode code points that AutoCAD treats as the same case-insensitive name; this produced 5 failures in both engines. Fixture now uses five distinct lowercase Vietnamese names. Those initial failures were not application failures.
- Final fixed reader: PASS 14 checks in LISPSYS=1 and PASS 14 in LISPSYS=0. Cases: exact DXF key, native table lookup, distinct Unicode identities, visible/editable source, frozen/off/invisible refusal, locked-readable but not editable, ASCII source, marker refusal, missing-layer refusal, native ssget membership. Evidence: C:/Users/ngleh/AppData/Local/Temp/h566-layer-check-kbfrsn98.
- Baseline control: --baseline extracts the HEAD reader using git show without changing/stashing the working tree. PASS 14 in LISPSYS=1; FAIL 7 in LISPSYS=0 (exact-native-key, native-lookup, distinct-unicode-keys, visible-unicode, editable-unicode, locked-readable, native-selection), expected nonzero exit. Evidence: C:/Users/ngleh/AppData/Local/Temp/h566-layer-check-6jjnl0a3.
- Offline: python -I scripts/check_drawing_inputs.py PASS 9 existing checks; python -I scripts/check_layer_lookup_legacy.py PASS source contract; git diff --check clean. Edited LSP has one UTF-8 BOM and CRLF only.
- Post-change graph: detect_changes(scope=all) sees one changed runtime file but zero indexed symbols/processes. The returned low summary is NOT proof of low risk: pre-edit impact remains UNKNOWN due to absent AutoLISP indexing.
- Review route: gsd-review invoked, but it supports external phase-plan reviews, not this unplanned code diff. No external review or repository transmission was performed.

## Resolution

root_cause: COM-derived layer-name strings are not reliable native table keys on legacy hosts; h566-read code 8 passed those lossy strings into every native layer lookup. This mechanism is supported by the user's '?' log and exercised with simulated COM/native API regression, but actual AutoCAD 2020/user-drawing confirmation is still pending.
fix: Read only code 8 through native entget inside h566-read. Preserve all other ActiveX reads, visibility/editability rules, original layer identities, loader/manifest, source entities and Undo behavior. No resolver, cache, table walk or sibling patches.
verification: |
  python -I scripts/check_layer_lookup_legacy.py: PASS (offline source contract).
  python -I scripts/check_drawing_inputs.py: PASS (9 offline checks).
  python -I scripts/check_layer_lookup_legacy.py --native "C:/Program Files/Autodesk/AutoCAD 2025/accoreconsole.exe": PASS 14 per engine (1 and 0), actual native DXF/table/selection APIs with explicitly simulated COM.
  python -I scripts/check_layer_lookup_legacy.py --baseline --native "C:/Program Files/Autodesk/AutoCAD 2025/accoreconsole.exe": expected FAIL in legacy mode, 7 failed assertions; Unicode mode passes.
  BOM/CRLF and git diff --check: PASS.
  Native AutoCAD 2020 / real user drawing: NOT RUN.
  No commits/pushes; user's active DWG untouched. One early fixture DWG was saved only in a new isolated temporary test directory; final regression uses unsaved disposable scratch drawings.
files_changed:
  - src/utils/entities.lsp
  - scripts/check_layer_lookup_legacy.py

## Remaining Limits / Native Follow-up

- Reload src/hoang_566.lsp with APPLOAD, run H566, re-pick both fields (previously remembered '?' names are not repaired automatically).
- LAYON does not THAW. If refusal persists, compare native layer 70/62 flags and entity Visible/60 before changing code again; genuinely hidden sources must stay refused.
- Prompt mojibake is a separate UTF-8-source/legacy-host display issue, unchanged. No source-format conversion was attempted.
- To inspect one refused entity without modifying it:
  `(progn (setq e (car (entsel "\nPick source: "))) (list (vla-get-Layer (vlax-ename->vla-object e)) (cdr (assoc 8 (h566-read e '(8)))) (tblsearch "LAYER" (cdr (assoc 8 (entget e)))) (cdr (assoc 60 (h566-read e '(60))))))`
- Reference: Autodesk LISPSYS documentation states value 0 matches AutoCAD 2020-and-earlier behavior and requires restarting after a change: https://help.autodesk.com/cloudhelp/2024/ENU/AutoCAD-Core/files/GUID-1853092D-6E6D-4A06-8956-AD2C3DF203A3.htm
