---
phase: quick-261107-hrx
plan: "01"
type: execute
wave: 1
depends_on: []
files_modified:
  - "D:/cty566/HuuNghi-ChiLang/HCL-VN2000-KML-20261107/HCL-DP-RS-PLA-Km30+087-Km32+000-VN2000.kml"
  - "D:/cty566/HuuNghi-ChiLang/HCL-VN2000-KML-20261107/HCL-DP-RS-PLA-Km30+087-Km32+000-VN2000.kmz"
autonomous: false
requirements: []
estimate:
  tokens: 12000
  raw_tokens: 12000
  tasks: 3
  confidence: low
must_haves:
  truths:
    - "Only the two new KML/KMZ exports are created; the source DWG remains byte-identical and unsaved."
    - "The export uses the user-confirmed VN-2000 Lang Son TM3 CRS and preserves supported geometry and labels without further CAD reduction."
    - "Both outputs parse and have matching nonempty geometry/labels and plausible bounds against the local reference; no metre-accuracy claim is made without survey control."
  artifacts:
    - path: "D:/cty566/HuuNghi-ChiLang/HCL-VN2000-KML-20261107/HCL-DP-RS-PLA-Km30+087-Km32+000-VN2000.kml"
      provides: "Standard KML export"
    - path: "D:/cty566/HuuNghi-ChiLang/HCL-VN2000-KML-20261107/HCL-DP-RS-PLA-Km30+087-Km32+000-VN2000.kmz"
      provides: "KMZ containing the equivalent KML export"
  key_links:
    - from: "saved DWG interpreted as EPSG:9215"
      to: "KML geographic coordinates"
      via: "Global Mapper 22.0 built-in VN-2000 / EPSG:6960 coordinate-frame transform"
    - from: "KML and KMZ contents"
      to: "final evidence"
      via: "archive/XML, labels, geometry, bounds, local-reference, and source-hash readback"
---

<objective>
Export the saved reduced HCL plan to two VN-2000 Lang Son map files while preserving the DWG and avoiding unsupported accuracy claims.
</objective>

<execution_context>
Exactly three sequential tasks. This planning agent must not launch or control AutoCAD or Global Mapper; the main conversation is the sole native-app operator. Do not edit/save the DWG, save a Global Mapper workspace, upload to Google, create scripts/tests/frameworks, or change ROADMAP/STATE. Stop on any identity, CRS, or import ambiguity; never overwrite.
</execution_context>

<context>
Source DWG: `D:/cty566/HuuNghi-ChiLang/HCL-DP-RS-PLA-Km30+087-Km32+000-DR-D-BINHDOTUYENCHINH V1.dwg`; supplied baseline: 2,619 native ModelSpace entities, Saved=true, DBMOD=0; SHA256 `C3CC72C5FA1E0BAFC6F59B11225B06FCF58BB5594D7E7C2C539BC5C22C9725BF`.
CRS: EPSG:9215, VN-2000 / TM3 107°15′ (lat0=0, lon0=107.25, k0=0.9999, false easting=500000 m, northing=0 m); use built-in VN-2000 datum and EPSG:6960 coordinate-frame 7-parameter transform.
Reference: local `MB ve tinh HNCL.kmz`, read-only, 32,552 placemarks, no NetworkLinks; sanity reference only, not survey control. Docs-only researcher is examining the installed Global Mapper 22.0 CHM.
Locked decisions: D-01 exact DWG/hash/baseline; D-02 registered GM 22.0 original executable; D-03 EPSG:9215 and built-in EPSG:6960 values; D-04 exactly two new exports, no overwrite/DWG or workspace save/upload/further reduction; D-05 reference is read-only sanity only; D-06 planner does not operate apps, main conversation only, local-CHM research only; D-07 report evidence and no metre-precision claim without actual survey control.
GitNexus impact on this new plan path returned target-not-found / `risk: UNKNOWN`; this is unindexed planning metadata, not a source symbol and not LOW.
</context>

<tasks>
<task type="auto">
  <name>Task 1: Snapshot the source and confirm the CRS/export procedure</name>
  <files>D:/cty566/HuuNghi-ChiLang/HCL-DP-RS-PLA-Km30+087-Km32+000-DR-D-BINHDOTUYENCHINH V1.dwg (read-only)</files>
  <action>Per D-01/D-03/D-06, confirm the exact DWG identity and supplied 2,619/Saved/DBMOD0 baseline; verify its SHA256 equals the stated value. Confirm the destination folder above does not exist. Consume the docs-only CHM findings for GM 22.0 import and KML/KMZ CRS behavior; record EPSG:9215 parameters and that EPSG:6960 is the built-in coordinate-frame operation. If research is incomplete, source CRS is unclear, or the folder exists, stop without opening either native app. Do not infer calibration from the reference.</action>
  <verify><automated>powershell.exe -NoProfile -Command "if ((Get-FileHash -Algorithm SHA256 -LiteralPath 'D:\cty566\HuuNghi-ChiLang\HCL-DP-RS-PLA-Km30+087-Km32+000-DR-D-BINHDOTUYENCHINH V1.dwg').Hash -ne 'C3CC72C5FA1E0BAFC6F59B11225B06FCF58BB5594D7E7C2C539BC5C22C9725BF') { exit 1 }"</automated><human-check>Record DWG identity/status and the version-specific CHM procedure; no AutoCAD/Global Mapper launch is part of planning.</human-check></verify>
  <done>Exact source/hash, saved baseline, empty output destination, and the documented EPSG:9215→KML transformation path are confirmed; otherwise execution is blocked before export.</done>
</task>
<task type="auto">
  <name>Task 2: Import the saved plan and export both files in registered Global Mapper 22.0</name>
  <files>D:/cty566/HuuNghi-ChiLang/HCL-VN2000-KML-20261107/HCL-DP-RS-PLA-Km30+087-Km32+000-VN2000.kml, D:/cty566/HuuNghi-ChiLang/HCL-VN2000-KML-20261107/HCL-DP-RS-PLA-Km30+087-Km32+000-VN2000.kmz</files>
  <action>Per D-02/D-03/D-04/D-06/D-07, the main conversation alone launches the installed, registered original `global_mapper.exe` (version 22.0), opens the exact saved DWG, interprets its coordinates as EPSG:9215, and exports standard geographic KML/KMZ using the built-in VN-2000/EPSG:6960 coordinate-frame transform once. Retain all supported current-plan geometry and labels; do not filter/reduce entities further, apply manual shifts/control points, or silently accept unsupported-import omissions. Export each named file into the new folder; create no workspace, sidecar, or other output. If import counts/content or CRS differs materially from the baseline, stop and report rather than guessing.</action>
  <verify><automated>powershell.exe -NoProfile -Command "foreach ($p in @('D:\cty566\HuuNghi-ChiLang\HCL-VN2000-KML-20261107\HCL-DP-RS-PLA-Km30+087-Km32+000-VN2000.kml','D:\cty566\HuuNghi-ChiLang\HCL-VN2000-KML-20261107\HCL-DP-RS-PLA-Km30+087-Km32+000-VN2000.kmz')) { if (!(Test-Path -LiteralPath $p) -or (Get-Item -LiteralPath $p).Length -le 0) { exit 1 } }"</automated><human-check>Confirm the registered v22.0 app, selected source, import warnings, CRS, and that exactly the two requested exports were made; no DWG/workspace save or Google upload.</human-check></verify>
  <done>Both nonempty exports exist at the specified paths with matching source content/projection settings; no other file or source drawing was written.</done>
</task>
<task type="auto">
  <name>Task 3: Validate KML/KMZ data, compare the local reference, and report limits</name>
  <files>D:/cty566/HuuNghi-ChiLang/HCL-VN2000-KML-20261107/HCL-DP-RS-PLA-Km30+087-Km32+000-VN2000.kml, D:/cty566/HuuNghi-ChiLang/HCL-VN2000-KML-20261107/HCL-DP-RS-PLA-Km30+087-Km32+000-VN2000.kmz</files>
  <action>Per D-01/D-04/D-05/D-07, read-parse the KML XML and the single embedded KML in KMZ without extracting extra files; confirm nonzero placemark/coordinate content, equivalent KML/KMZ counts, expected labels/geometry, and geographic bounds. Compare extent and recognizable labels/geometry with the uniquely identified local `MB ve tinh HNCL.kmz`; do not expect equal counts or treat it as precision control. Confirm the output folder contains exactly the two exports and recheck the DWG SHA256. Report exact absolute paths, byte sizes, counts/bounds, import omissions, reference comparison, unchanged hash, and explicitly state that no actual survey control points were available, so metre-level accuracy is unverified.</action>
  <verify><automated>powershell.exe -NoProfile -Command "$ErrorActionPreference='Stop'; Add-Type -AssemblyName System.IO.Compression.FileSystem; $a=[xml](Get-Content -Raw -LiteralPath 'D:\cty566\HuuNghi-ChiLang\HCL-VN2000-KML-20261107\HCL-DP-RS-PLA-Km30+087-Km32+000-VN2000.kml'); $z=[IO.Compression.ZipFile]::OpenRead('D:\cty566\HuuNghi-ChiLang\HCL-VN2000-KML-20261107\HCL-DP-RS-PLA-Km30+087-Km32+000-VN2000.kmz'); try {$e=@($z.Entries | Where-Object {$_.FullName -match '\.kml$'}); if($e.Count -ne 1){throw 'KMZ KML entry count'}; $r=[IO.StreamReader]::new($e[0].Open()); try {$b=[xml]$r.ReadToEnd()} finally {$r.Dispose()}; foreach($d in @($a,$b)){if($d.GetElementsByTagName('Placemark').Count -eq 0 -or $d.GetElementsByTagName('coordinates').Count -eq 0){throw 'KML content missing'}}; if($a.GetElementsByTagName('Placemark').Count -ne $b.GetElementsByTagName('Placemark').Count){throw 'KML/KMZ counts differ'}} finally {$z.Dispose()}; if((Get-FileHash -Algorithm SHA256 -LiteralPath 'D:\cty566\HuuNghi-ChiLang\HCL-DP-RS-PLA-Km30+087-Km32+000-DR-D-BINHDOTUYENCHINH V1.dwg').Hash -ne 'C3CC72C5FA1E0BAFC6F59B11225B06FCF58BB5594D7E7C2C539BC5C22C9725BF'){throw 'DWG hash changed'}"</automated><human-check>Inspect parsed/visible labels, geometry and bounds against the local KMZ; verify no NetworkLinks or extra outputs. Do not claim survey precision from this comparison.</human-check></verify>
  <done>Both archives are parseable and equivalent in placemark count; geometry, labels and bounds have a documented local-reference sanity check, the original hash is unchanged, and precision limitations are stated.</done>
</task>
</tasks>
<threat_model>
| Threat | Severity | Mitigation |
|---|---|---|
| Wrong source or accidental DWG overwrite | high | Exact path and SHA256 before/after; export-only paths; no save. |
| CRS/datum misassignment or double transform | high | Confirm EPSG:9215 parameters and built-in EPSG:6960 operation before export; stop on ambiguity. |
| Lost geometry/labels or misleading precision | medium | Readback XML/counts/bounds/reference check; explicitly disclose missing survey control. |
| T-261107-hrx-SC package risk | high | No packages/installations; use only registered Global Mapper and built-in OS archive/XML support. |
</threat_model>

<source_audit>
| Source | Coverage |
|---|---|
| GOAL | Quick request: two-file VN-2000 export, Tasks 1–3. |
| REQ | No Phase requirement applies; this separate native-app task does not claim H566 requirements or alter ROADMAP. |
| RESEARCH | Local CHM findings, confirmed EPSG parameters, and read-only KMZ reference are consumed in Tasks 1–3. |
| CONTEXT | D-01 through D-07 supplied constraints are implemented in the corresponding task actions. |
</source_audit>

<success_criteria>
Only the two named exports exist; their KML data parses and is equivalent, source SHA256 remains unchanged, and the result includes explicit CRS, bounds, size, reference-check, and no-survey-control evidence. No source, DWG, workspace, roadmap, state, or Google upload is changed.
</success_criteria>

<output>
Return execution evidence directly in the main conversation; do not create a separate report, stage, commit, or save the DWG.
</output>
