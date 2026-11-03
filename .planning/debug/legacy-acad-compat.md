---
status: awaiting_human_verify
trigger: "rà soát và sửa lại code autolisp để lisp có thể sử dụng các bản acad thấp"
created: 2026-11-03
updated: 2026-11-03
---

## Current Focus

hypothesis: Remaining legacy failures came from lossy COM string reads and raw UTF-8 LSP literals. Native DXF keys and ASCII Unicode escapes preserve identity across the Unicode/legacy engines; native text escape hex digits also need excluding from station-number parsing.
test: Fixed readers pass 26 checks per engine on the SAME real-Unicode scratch DWG; APPLOAD/46 modules and callbacks pass 15 per engine; visibility checker passes 14 per engine. Offline 9-check suite, source-literal scan and encoding checks pass. Baseline control still fails the emulated lossy string cases.
expecting: The user's AutoCAD2020 accepts sample picks/registration, displays readable prompts, and completes drawing operations and one Undo on a drawing copy.
next_action: User tests a fresh AutoCAD2020 session on a COPY of the DWG; real older-host GUI/geometry/Undo verification remains pending.

## Scope / Constraints

- User authorizes a broader legacy-compatibility fix; reported host remains full Windows AutoCAD2020. Do not claim all past versions tested.
- Initial HEAD dfcf7b8 on branch fix/noi-net-thap; working tree was clean. No commits/pushes were made.
- APPLOAD entry, public H566 and ordered 46-module manifest are preserved. No new module, command, runtime cache, translation framework or locale/font dependency.
- Source LSP/DCL remain UTF-8, exactly one BOM, CRLF. DCL unchanged. No user's source entities, active drawing, Windows locale or regular AutoCAD profile were changed/saved.
- Only unique /isolate Core Console profiles and generated scratch DWGs were used. Saving a fixture in a new temporary directory is not saving the user's DWG.
- Native numeric COM, geometry, colors, ownership and Undo behavior remain unchanged.

## Root Causes and Fixes

1. `h566-read` still obtained TextString and Linetype through COM. It now reads native text/linetype/layer fields from one local entget result. New `h566-text` joins all repeated DXF3 chunks plus final DXF1 for long MTEXT; `h566-ltype` preserves the omitted-DXF6 => ByLayer default. Numeric/geometry getters remain unchanged.
2. `cp-reg-com-data` used GetXData and `cp-reg-com-ed` used vla-get-Layer. They now use entget with explicit H566REG app filtering and native layer/type fields. `(T nil)` for readable/no-app and nil for unreadable/invalid are preserved. Historical function names stay; cp-reg-com-data's parameter is now ename and both in-tree callers were updated. cp-reg-com-val is retained for numeric variants/safearrays.
3. Raw UTF-8 Vietnamese literals are mojibake under LISPSYS=0. Converted 532 literals in 32 LSPs to single-backslash `\U+XXXX` source escapes. No runtime transcoder or alternate bundle is needed. Unicode mode evaluates the same code points; legacy mode evaluates native escaped text. Comments stay unchanged; DCL remains UTF-8 (Autodesk documents support since2013).
4. Native legacy text contains canonical backslash-U-plus-hex escapes. The old cpg-flat-l kept their '+' and digits as station-number characters. It now skips a complete valid 7-character escape before retaining K/M/digits/decimal characters. Short/non-escape sequences remain safe. CSV/registration/quantity/station-label callers were confirmed.

## Graph and Caller Evidence

- Query/context/impact do not resolve AutoLISP defuns; risk UNKNOWN is unresolved, not low. Pre-edit upstream impact was run for all 78 functions touched by the literal migration, plus native reader/registration functions and cpg-flat-l. Text references/callers were enumerated after those misses. Migration report: C:/Users/ngleh/AppData/Local/Temp/h566-source-probe-g2yxt8ll/literal-impacts.json (78 UNKNOWN, no HIGH/CRITICAL tool result in these LSP targets).
- cp-reg-com-data has two in-tree calls, h566-read and cp-reg-com-ed. cp-reg-com-ed has three registration-box call sites, all guarded and consuming the same 0/8/-3 shape. Code1 callers parse station/elevation or store/report text; code6 callers copy native linetype into entmake.
- Shared Python form_text was considered for source-contract normalization, but impact reported HIGH with four callers. It was NOT edited. Only check_key_registries and check_snapshot_retirement (pre-edit LOW) normalize equivalent Unicode escape spelling locally; all their existing assertions remain.
- Post-change detect_changes maps three indexed Python test functions and eight test flows, summary HIGH. It does NOT map the LSP symbols; this is not a runtime LSP all-clear. All affected Python test flows were exercised by the successful source/native checkers. No commit was made.
- gsd-review was invoked per routing rule but only supports phase-plan external reviews, not this unplanned source change. No external source transmission or independent review was run.

## Evidence / Verification

- Source decoding probe in isolated AutoCAD2025: raw UTF-8 `Lý trình` becomes byte sequences under engine0. Single-backslash Unicode source escapes produce correct Unicode in1 and native escaped strings in0; nested read/eval callbacks also preserve the expected field. `princ` renders the escaped prompt correctly in the console. Core Console load_dialog returns -1, so DCL/GUI are not visually verified.
  Evidence: C:/Users/ngleh/AppData/Local/Temp/h566-source-probe-g2yxt8ll/ (probe/run.py and unicode/legacy results).
- Exact mechanical equivalence: decoding the new source escape spelling reproduces HEAD byte-for-byte after newline normalization in 31 literal-only files, including all comments/geometry/control flow. The three functional files (entities, registration-record, csv-parse) are verified separately. src/hoang_566.lsp only changes message literals; manifest and loader logic are unchanged. DCL is unchanged.
- `python -I scripts/check_drawing_inputs.py`: PASS 9 existing offline source-contract checks, not drawing UAT.
- `python -I scripts/check_layer_lookup_legacy.py --native "C:/Program Files/Autodesk/AutoCAD 2025/accoreconsole.exe"`: PASS 14 checks per engine (1/0). Its legacy fixtures are synthetic native keys; do not present them alone as real Unicode COM evidence.
  Evidence: C:/Users/ngleh/AppData/Local/Temp/h566-layer-check-5v2anxee.
- `python -I scripts/check_legacy_native_reads.py --native "C:/Program Files/Autodesk/AutoCAD 2025/accoreconsole.exe"`: PASS 26 checks per engine. Fixture created with actual Unicode in1, saved only to a disposable fixture.dwg, then reopened via /i in fresh1/0 processes. Same persisted handles prove actual Unicode TEXT, long MTEXT including Unicode tail, layer, linetype and H566REG survive native readback. Also tests ByLayer omission, other/no app and erased metadata. Only COM/liveness access unavailable in Core Console is stubbed.
  Evidence: C:/Users/ngleh/AppData/Local/Temp/h566-native-reads-t_zd1rt0.
- The same reader command with --baseline uses git show HEAD without stash/revert. Expected FAIL in11 emulated COM-loss/invalid cases; ASCII600-character MTEXT and ByLayer still pass. The stub reconstructs full MTEXT in both modes: it does NOT invent an old-COM truncation defect. This control demonstrates the modeled loss, not measurement of COM on real2020.
  Evidence: C:/Users/ngleh/AppData/Local/Temp/h566-native-reads-l4w_n0js.
- `python -I scripts/check_legacy_source.py --native "C:/Program Files/Autodesk/AutoCAD 2025/accoreconsole.exe"`: PASS15 per engine, actual entry+all46 modules, public command, common keys, station/drawing/quantity callback read/eval, Unicode station prefix/suffix/bare number, short escape and settings data roundtrip. UI endpoints action_tile/done_dialog are stubbed; actual DCL is not opened.
  Evidence: C:/Users/ngleh/AppData/Local/Temp/h566-source-check-_rlqos9u.
- All three focused checkers pass their offline modes. git diff --check clean. All48 LSP/DCL files pass UTF-8, exactly-one-BOM, CRLF-only validation. Generated Python bytecode was removed.

## Resolution

root_cause: Legacy AutoLISP does not interpret raw UTF-8 source literals like a Unicode host, and COM-derived strings are not reliable native entity/table/XData keys. Native escaped text must also be treated atomically by the station parser.
fix: Native string/registration reads plus lossless Unicode source-escape spelling throughout LSP literals and the station escape guard. Keep all numeric COM/Undo and existing entry/layout intact.
verification: Automated checks above PASS, baseline modeled failures reproduced. Actual AutoCAD2020 desktop/GUI/operation/Undo and any other old release NOT RUN. No commit/push; active user DWG untouched.
files_changed: Native readers/entities, registration-record, csv-parse; mechanical literals across32 LSPs; README; focused test/checker updates; GSD state/debug record. DCL and manifest unchanged.

## Native UAT / Limits

1. Copy the COMPLETE updated src tree, not just the entry or two functions. Prefer ASCII install path C:/h566 on older hosts.
2. Start a new AutoCAD2020 session, APPLOAD the normal entry, run H566. Re-pick fields if old settings stored '?' or mojibake; lost characters are not guessed/repaired automatically.
3. On a DWG COPY confirm station/guide picks, registration/readback, needed CPDG/K98/lowline operations and one owned Undo. Truly off/frozen/invisible sources remain refused; LAYON does not THAW.
4. DCL UTF-8 establishes a platform floor of2013 for this UI strategy, not an empirically tested support promise for2013–2020. Windows full AutoCAD/VisualLISP/ActiveX is still required; old LT and pre2013 are not claimed.
5. Legacy file exports may expose native escaped strings according to existing file-I/O behavior; no new UTF-8 CSV encoder or Windows-wide code-page change was introduced.

## References

- https://blog.autodesk.io/using-unicode-characters-in-dcl-files/ — UTF-8 DCL support since2013; no rewrite needed.
- https://help.autodesk.com/cloudhelp/2024/ENU/AutoCAD-Core/files/GUID-1853092D-6E6D-4A06-8956-AD2C3DF203A3.htm — engine0 legacy behavior and restart requirement.
- https://help.autodesk.com/cloudhelp/2015/ESP/AutoCAD-AutoLISP/files/GUID-037BF4D4-755E-4A5C-8136-80E85CCEDF3E.htm — command-s introduced2012, not2015.
