---
status: resolved
trigger: "H566 mở rộng đáy K98: dong-hang-khong-xac-dinh; đọc 13 đáy, bỏ qua 13. Km 36 + 300.00, cọc H3."
created: 2026-11-03
updated: 2026-11-04
---

## Current Focus

root_cause: A separate floor-only source duplicates the actual bottom edge of the right K98 profile. The internal-lift filter excluded only strokes above a lower floor, not this exact coincident edge, so the profile and its own bottom were counted as two competing outer objects.
next_action: User reloads src/hoang_566.lsp and retries H566 at H3. Actual EXTEND, K95 publication and Undo UAT remain pending; do not claim drawing creation from pure fixture checks.

## Incident boundary

Earlier SendCommand diagnostic expressions were malformed and left AutoCAD continuation prompts and access violations. The hanging PowerShell task b4z1za5u1 was stopped on 2026-11-04. No further LISP/SendCommand probes or actions were sent to the live drawing.

After the user supplied H3, a bounded COM property-only check established CMDACTIVE=0 and IsQuiescent=true. Temporary, uniquely named COM selection sets read source properties and were deleted; no source entity, command, layer, view, trust setting or DWG save was used. Name, Saved, ModelSpace.Count, CLAYER and DBMOD matched before/after. Subsequent native computation used separate Core Console processes with fresh isolated folders and no input DWG, never the live AutoCAD instance.

## Actual H3 evidence

- Station text F21FB is `Km 36 + 300.00`; registration circle 29DEF5F has centre/axis X=436645.75420944765, Y=2442079.2923727664, radius 70.
- Exactly 13 configured K98 records were read, matching the user's log. The captured geometry is checked in as scripts/fixtures/k98_h3.json. It preserves exact vertex/bounds coordinates, with layer/owner aliases that preserve equality relations.
- Left profile 274885B has gap 10.25. Right profile 274885F has gap 8.000103793572634. Source 274885E has exactly the same two endpoints as the right profile's bottom edge, on the same layer, plane and owner, and the same gap. Middle profile 2748857 has gap 6.749891601561103.
- Before the fix, nine internal strokes were excluded but 274885E survived: four eligible objects, two opposite-side candidates at the cutoff, cp-k98-class correctly refused with dong-hang-khong-xac-dinh.
- The shared classifier's ambiguity refusal is not removed or weakened.

## Fix

Only kb-lift-p in src/functions/k98-side.lsp changes for this bug: a fully attached, same-layer/space floor stroke is also redundant if each uncovered segment exactly duplicates a real edge of the containing side-bearing profile. Reuses cp-dap-trace-edge-eq; supports reversed edge direction. Exact XYZ contact remains mandatory; no tolerance increase, gap closure, grouping of independent profiles, or handle-based tiebreaking.

The population becomes three real profiles; the existing classifier selects 274885B and 274885F as outer, and keeps 2748857 as middle. Existing finite same-side K95 clipping stays unchanged.

## Graph evidence

Upstream impact for kb-lift-p returned not found / risk UNKNOWN. Exact text search confirms its sole runtime caller is kb-out-sides. The latter serves the bottom-extension path; the shared classifier and side-extension code were not edited. Existing graph processes do not resolve the AutoLISP runtime; detect_changes saw changed files but zero mapped symbols and is not a clean graph safety verdict.

## Verification

1. `powershell.exe -NoProfile -NonInteractive -File scripts/check_k98_lifts.ps1`
   - RED before fix: eligible 274885B,274885F,274885E,2748857; nil outer pair; dong-hang-khong-xac-dinh; duplicate/reversed-floor assertions failed.
   - GREEN after fix: NATIVE-H3-LIFTS=PASS; captured=13; eligible=3; outer=274885B,274885F.
   - Production lift/role functions execute in isolated AutoCAD Core Console; only captured source validation/owner reads are stubbed. Covers duplicate/reversed edge, independent same-span stroke, 1e-7 near contact, other plane, owner and layer.
   - Final evidence: C:/Users/ngleh/AppData/Local/Temp/h566-lifts-f0971d7ccb9842ebbe141122cf2489b9.
2. Existing K98/K95 (21 assertions) and K95 anchor bodies were rerun in isolated Core Console, not through their live SendCommand bridges: both PASS.
   - Evidence: C:/Users/ngleh/AppData/Local/Temp/h566-isolated-reg-44af1fd3dcaa41bd83d4af3028cf6db2.
3. `python -I -X utf8 scripts/check_drawing_inputs.py`: PASS, nine offline checks.
4. `python -I -X utf8 scripts/check_legacy_source.py`: PASS portable source literals; older-host UAT not run.
5. Modified LSP files preserve exactly one UTF-8 BOM and CRLF. git diff --check passed.

## Changed files for this bug

- src/functions/k98-side.lsp (kb-lift-p only; preserves the prior uncommitted K95 enhancement)
- scripts/check_k98_lifts.ps1
- scripts/fixtures/k98_h3.json
- This debug record and coordinator STATE.md bookkeeping

No git add, commit, push or checkout. No source/DWG modification during capture or native fixtures. Actual GUI/EXTEND/result/one-U acceptance still pending.
