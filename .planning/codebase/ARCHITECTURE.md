<!-- refreshed: 2026-10-31 -->
# Architecture

**Analysis Date:** 2026-10-31

## System Overview

This is an AutoLISP (AutoCAD) drawing-production tool loaded through a single APPLOAD entry. There is no build step, package manager, or compiled artifact: `src/hoang_566.lsp` resolves an install root, validates a hard-coded manifest of 46 `.lsp` modules, then `load`s them in order into one global AutoLISP namespace. All UI is AutoCAD DCL, all drawing work is native AutoCAD commands/ActiveX, and all durable user settings live in one environment-variable string.

```text
APPLOAD
  └─ src/hoang_566.lsp                 loader: root discovery, manifest, preflight, sequential load
       │
       ├─ 46 modules under src/        one global symbol namespace, no module system
       │    ├─ utils/entities.lsp      entity/COM readers, vector math, visibility, retag
       │    ├─ functions/*.lsp         domain pipelines (trim/weld, K98, bocat, DAP, quantity, CSV)
       │    ├─ inputs/*.lsp            UI input model (key registry, layer lists, region capture)
       │    ├─ screens/*.lsp           DCL pages, c:H566 loop, snapshot persistence, migration
       │    └─ actions/*.lsp           h566-op-* operation bodies (GUI entry points)
       │
       └─ 14 startup forms             guarded self-tests / state initialization / snapshot load
            (vl-load-com, demos, gui-snap-once)

AutoCAD drawing (read/write, current drawing only)
  ├─ source entities                LINE / LWPOLYLINE / POLYLINE / TEXT / MTEXT / ...
  ├─ registration markers          owned entities carrying H566REG V2 XDATA
  ├─ generated layers              566_CPDG_LDXKC, 566_CPDG_TC, 566_K98_LDXKC,
  │                                566_K98_TC, 566_LOPDAP, H566_dongtk, H566_vongtron
  └─ CSV exports                   user-chosen file path via getfiled

Session store
  └─ env var H566_GUI_SETTINGS_V1   data-only Lisp list (read with `read`, validated)
```

## Component Responsibilities

| Component | Responsibility | File |
|-----------|----------------|------|
| Loader entry | Root resolution, manifest preflight, sequential `load`, load flag | `src/hoang_566.lsp` |
| Dialog resource | Five DCL dialog definitions and widget keys | `src/hoang_566.dcl` |
| Entity adapter | DXF-code reads over ActiveX/COM, polyline vertices, entity tails, vector math, visibility, output retag | `src/utils/entities.lsp` |
| GUI shell | `c:H566`, page routing, request loop, DCL path resolution | `src/screens/main.lsp` |
| Station page | Station/guide/TK fields, X calibration, page fill/actions | `src/screens/station.lsp` |
| Drawing page | Layer-list fields, operation button table, `gui-op` dispatch and window capture | `src/screens/pld.lsp` |
| Quantity page | KL layer list, Tính and Quét X/cao độ entry points | `src/screens/kl.lsp` |
| Layer subdialog | Add/remove/clear layer list modal loop | `src/screens/layers.lsp` |
| Conflict migration | Legacy-vs-current settings conflict dialog and resolution | `src/screens/conflict.lsp` |
| Settings snapshot | `H566_GUI_SETTINGS_V1` save/validate/load, seed normalization | `src/screens/snapshot.lsp` |
| Input keys/layers/region | Key registry, alist field model, transaction-style field picks, zoom+crossing capture | `src/inputs/keys.lsp`, `src/inputs/layers.lsp`, `src/inputs/region.lsp` |
| Operation bodies | Error/undo-guarded `h566-op-*` commands | `src/actions/*.lsp`, `src/functions/csv-export.lsp` |
| Trim/weld engine | Line selection, path chaining, weld/repair helpers and demos | `src/functions/trim-select.lsp`, `trim-weld.lsp`, `trim-repair.lsp` |
| Low-line path | Lower-path traversal for "nối nét thấp" | `src/functions/lowline-run.lsp` |
| K98 side/boundary | K98 bottom extension, side classification, layer sourcing | `src/functions/k98-side.lsp`, `k98-class.lsp`, `k98-layers.lsp` |
| Box/cut packing | Box records, packing into cells, unions, cover tests | `src/functions/bocat-pack.lsp`, `bocat-records.lsp` |
| Chain/geometry core | Chain geometry, inside/hit tests, seeds, pockets, zoom | `src/functions/kg-chain.lsp`, `geometry-core.lsp`, `geometry-boundary.lsp`, `geometry-zoom.lsp` |
| Registration | H566REG app, V2 XDATA schema, marker creation and decode | `src/functions/registration-record.lsp`, `registration-box.lsp`, `registration-one.lsp` |
| Station resolution | One resolved station row per label, role classification | `src/functions/station-resolve.lsp`, `station-roles.lsp` |
| DAP | Source graph/noding, greedy CCW walk, live result creation and audit | `src/functions/dap-trace.lsp`, `dap-topology.lsp`, `dap-jobs.lsp`, `dap-audit.lsp` |
| Output validation | Pre-run snapshots, ownership buckets, readback acceptance | `src/functions/boundary-records.lsp` |
| Boundary orchestrator | `cp-bo-run` lifecycle, UNDO group, result layers, wrappers | `src/actions/boundary.lsp` |
| Quantity | CSV parsing/normalization, shape validation, row binding, report writing | `src/functions/csv-parse.lsp`, `quantity-parse.lsp`, `quantity-shapes.lsp`, `quantity-rows.lsp`, `quantity-report.lsp` |
| CSV export / CPDGX | Registered-guide CSV export and standalone export body | `src/functions/csv-export.lsp` |

## Pattern Overview

**Overall:** Single-entry, ordered-manifest, global-namespace script architecture with prefixed function families and a dialog-request loop.

**Key Characteristics:**

- **One public command.** The loaded source defines exactly one `defun c:`: `c:H566` at `src/screens/main.lsp:136`. Every other entry point is a plain function (`h566-op-*`) invoked from the dialog loop or preserved as a non-GUI body.
- **No build, no modules, no dependency injection.** `load` concatenates definitions into one global namespace. Prefixes (`tb-`, `kb-`, `bc-`, `kg-`, `cp-`, `cp-reg-`, `cp-dap-`, `ltq-`, `cpg-`, `gui-`, `lt-gui-`, `h566-`) are the only module boundary.
- **Runtime symbol resolution.** AutoLISP resolves calls when executed, so a function defined in an earlier module can call a later module at runtime. Load order is only load-bearing for the 14 top-level startup forms, which must find every symbol they call already defined.
- **Dialog-driven UI.** DCL callbacks never run an operation directly. They post a request into `*GUI-REQ*` and close the dialog with `(done_dialog 5)`; the `c:H566` while-loop reopens the page and routes the request. This keeps the window complete before any prompt or drawing edit starts.
- **Native-first drawing edits.** Geometry is produced by `_.-BOUNDARY` (`src/functions/geometry-boundary.lsp:347`), `entmake` (`src/functions/dap-trace.lsp:233`, `src/actions/dongtk.lsp:85`, etc.), or native `EXTEND`-style command flows. Every output is read back and validated before being reported as made.
- **Owned, reversible mutations.** Each operation opens its own UNDO group and closes only that group (`cp-undo-ready` / `cp-undo-close` in `src/actions/boundary.lsp:4-24`). Only entities proven to belong to the current run's tail are retagged or deleted (`h566-tail` in `src/utils/entities.lsp:120`).
- **Data-only persistence.** `H566_GUI_SETTINGS_V1` is written with `vl-prin1-to-string` and read with `read` only after `gui-snap-ok` shape validation (`src/screens/snapshot.lsp:38-192`). It is never evaluated.

## Layers

**Bootstrap / Loader layer:**
- Purpose: Establish install root, validate all module paths, load modules, expose `*H566-LOAD-OK*`.
- Location: `src/hoang_566.lsp`
- Contains: Path normalization, manifest validation, registry history discovery, sequential `load` with `vl-catch-all-apply`.
- Depends on: AutoCAD `findfile`, `load`, `vl-registry-read`, `vlax-product-key`, `CPROFILE`.
- Used by: APPLOAD only.

**Shared utility layer:**
- Purpose: Read only the requested entity fields, provide geometry primitives and output color/layer rules.
- Location: `src/utils/entities.lsp`
- Contains: `h566-object`, `h566-read`, `h566-polyverts`, `h566-tail`, `h566-retag`, `cp-source-visible-p`, vector math (`tb-v-`, `tb-dot`, `tb-cross`, `tb-len`), `cp-mat-aci`.
- Depends on: ActiveX via `vl-load-com`; later modules are called at runtime (e.g. `cp-reg-com-val`), never at load time.
- Used by: every other layer.

**Input model layer:**
- Purpose: Hold and validate the UI input model: label→layer-string alist, label→sample-ENAME alist, radius, calibration scalars, captured window/selection.
- Location: `src/inputs/keys.lsp`, `src/inputs/layers.lsp`, `src/inputs/region.lsp`
- Contains: Key registries, field pick transactions, add/remove/clear with rollback, `gui-capture`, `cp-window-ssget`.
- Depends on: utility layer, snapshot save, domain readers (`cpg-pick`, `tb-segs`, `kg-*`).
- Used by: screens and operations.

**Screen / coordination layer:**
- Purpose: Own dialogs, page dispatch, request routing, settings persistence, legacy migration.
- Location: `src/screens/*.lsp`
- Contains: `c:H566`, `gui-show`, `gui-request`, `gui-page`, page fill/action tables, `gui-snap-save/load/ok/once`, conflict dialog.
- Depends on: inputs, actions, snapshot; all domain helpers indirectly.
- Used by: the AutoCAD command line (`H566`).

**Action layer:**
- Purpose: Implement one user operation each, with prompts, scope capture, error handler, undo group, result reporting.
- Location: `src/actions/*.lsp`, plus `h566-op-cpdgx` in `src/functions/csv-export.lsp`
- Contains: `h566-op-giuak98`, `h566-op-bienk98`, `h566-op-morongbienk98`, `h566-op-danhcap`, `h566-op-bocat`, `h566-op-dongtk`, `h566-op-cpdg`, `h566-op-bok98`, `h566-op-bolopdap`, `h566-op-cpdgx`.
- Depends on: all function layers.
- Used by: `gui-op` (`src/screens/pld.lsp:31`), `station-gui-actions` (`src/screens/station.lsp:60`), or directly by a LISP caller for the preserved non-GUI bodies.

**Domain function layer:**
- Purpose: Pure or native-read/write pipelines that compute records, jobs, geometry, quantities, and exports.
- Location: `src/functions/*.lsp`
- Contains: Trim/weld chain walking, K98 classification/side extension, bocat box packing, station resolution, registration/XData, DAP graph/walk/audit, quantity CSV report, CSV export.
- Depends on: utility layer and each other through runtime calls.
- Used by: action layer and screens.

## Data Flow

### Primary Request Path (drawing operation)

1. User runs `H566`; `c:H566` seeds UI state and resolves any pending legacy settings conflict (`src/screens/main.lsp:136-193`).
2. `gui-show` loads `hoang_566.dcl`, picks `station_gui`, `kcs_gui`, or `lt_gui`, fills fields, registers `action_tile` callbacks, and calls `start_dialog` (`src/screens/main.lsp:86-128`).
3. A button callback calls `gui-request`, which stores `(page field act)` in `*GUI-REQ*` and returns code 5 (`src/screens/main.lsp:65-68`).
4. The `c:H566` loop sees rc 5, saves settings, and dispatches by `act` (`pick`, `field-clear`, `layers`, `clear`, `op`, `run`, `quad`) (`src/screens/main.lsp:167-187`).
5. For `op`, `gui-op` (`src/screens/pld.lsp:31-78`) prompts two corners, calls `gui-capture` (zoom window, native Crossing `ssget`, restore view) and binds `*GUI-FROM*`, `*GUI-WIN*`, `*GUI-ZONE*`.
6. The matching `h566-op-*` body runs with the captured zone. It installs its own `*error*`, disables OSNAP/CMDECHO, opens an owned UNDO group, reads only visible source entities, and produces output.
7. Output is verified by readback. For `entmake` DAP rings, `cp-dap-trace-make` checks type, layer, color, closure flag, elevation, space, and exact vertex ring (`src/functions/dap-trace.lsp:219-261`). For `-BOUNDARY` results, `cp-bo-try` takes the entity tail after the request, retags it, and returns a signed count (`src/functions/geometry-boundary.lsp:331-380`).
8. For DAP live, `cp-dap-accept` re-reads only entities appended after the marker, validates each with `cp-dap-valid`, deletes rejected owned new entities, and reports a negative count if cleanup cannot be proven (`src/functions/boundary-records.lsp:240-274`).
9. The operation closes its undo group, restores system variables, clears the GUI scope flags, and prints a status line. The dialog loop reopens.

### Startup / Load Path

1. APPLOAD runs `src/hoang_566.lsp`; `(vl-load-com)` enables ActiveX (`src/hoang_566.lsp:27`).
2. `h566-loader-root` honors explicit `*H566-LOAD-ROOT*`; otherwise it collects roots from the support search path and the product/profile APPLOAD registry history, refuses multiple distinct roots, and falls back to `C:/h566` (`src/hoang_566.lsp:118-143`).
3. `h566-loader-plan` validates every manifest entry (relative `.lsp`, no `..`, no drive colon) and refuses the whole load if one is missing (`src/hoang_566.lsp:145-160`).
4. `h566-loader-load-all` loads paths in manifest order, stopping on a native error; `load` returning nil is not treated as an error (`src/hoang_566.lsp:162-175`).
5. Module top-level forms execute in load order: `vl-load-com`, guarded demos (`tb-weld-demo`, `tb-lay-list-demo`, `tb-low-demo`, `kg-low-end-demo`, `kg-keep-demo`, `gui-stat-demo`, `cp-inside-demo`, `cp-gui-demo`, `cp-fix-demo`, `cpg-bind-demo`, `cpg-disk-demo`), the `*cp-in-err*`/`*cp-quiet*` reset (`src/functions/geometry-zoom.lsp:17`), and `gui-snap-once` (`src/functions/csv-export.lsp:412`).
6. `gui-snap-once` loads `H566_GUI_SETTINGS_V1` once per session; the `*H566-GUI-LOADED*` guard survives a later APPLOAD so in-session edits are not overwritten (`src/screens/snapshot.lsp:196-203`).

### Input Binding Path

1. Station page "Chọn" callbacks request `pick`; `gui-field-bind` → `gui-field-pick` validates the row and picks either a TEXT/MTEXT/guide sample or a radius (`src/inputs/layers.lsp:30-88`).
2. A text/guide pick calls `cpg-pick`, which rejects markers on the output layer, hidden sources, blocked layers, and unreadable geometry, re-asking on marker taps (`src/screens/station.lsp:160-179`).
3. A successful text pick stores the layer in `*GUI-LAY*` and the sample ENAME in `*GUI-ROWS*`, then invalidates the affected calibration scalar: Lý trình clears the station offset; Dóng TK clears both offsets; Text TK clears the TK offset (`src/inputs/layers.lsp:42-53`).
4. Multi-layer fields open `gui-lay-loop` → `gui-lay-show` (`layers_gui`), which supports transactional Add, numeric Remove, Clear, and field-clear; every committed mutation calls `gui-snap-save` and rolls back in memory if the store write fails (`src/screens/layers.lsp:51-102`).
5. Layer strings are canonical comma-separated lists; helpers `tb-lay-list`, `cp-gui-join`, `gui-lay-add`, `gui-lay-count` mediate between display count and stored list.

### Settings Persistence Path

1. `gui-snap-save` builds `(key value)` pairs for common keys, numeric fields, KL list, page, and version, then writes `(vl-prin1-to-string out)` to `H566_GUI_SETTINGS_V1` via `setenv` (`src/screens/snapshot.lsp:38-79`).
2. On load, `read` parses the string as data; `gui-snap-ok` accepts only known keys with allowed shapes, rejects duplicates/unknown keys/invalid values, and `gui-snap-load` assigns only validated values (`src/screens/snapshot.lsp:83-192`).
3. A legacy snapshot without `h566-ver` is classified by `gui-mig-classify`. Equal current/legacy sets are folded silently; a real conflict stores both candidate sets in `*H566-MIG*` and blocks save until the conflict dialog resolves it (`src/screens/conflict.lsp:6-86`).

### Quantity Reporting Path

1. `lt-gui-run` validates Lý trình and KL fields, asks for a window, then calls `cpg-export` (`src/screens/kl.lsp:122-155`).
2. `cpg-export` reads registered guide pairs first (`cp-reg-dongs`), then station text on the selected layers, binds each station to a registered axis X, classifies KL shapes, accumulates per-layer areas, asks for a CSV path, and writes header plus rows (`src/functions/csv-export.lsp:17-377`).
3. `lt-gui-quad-run` validates Lý trình, KL, Text TK and the TK calibration, then calls `ltq-report` (`src/screens/kl.lsp:45-117`).
4. `ltq-report` reads Text TK, station headings, registered rows and shapes in one layout, computes top-edge X/Y and status per object, refuses unsafe layer names, and writes the CSV after rejecting an existing target file (`src/functions/quantity-report.lsp:6-259`, write block `220-252`).
5. Both exporters are read-only with respect to the drawing; they never save or modify it.

### DAP Live Path

1. `gui-op` captures a zone; `h566-op-bolopdap` calls `cp-bo-run "DAP"` with the ordered "Bo K95" layer list (`src/actions/boundary.lsp:548`).
2. `cp-bo-run` gathers visible K95 records, filters to station circles, reads pre-run result ownership, and asks `cp-dap-trace-jobs` for jobs (`src/actions/boundary.lsp:167-219`).
3. `cp-dap-trace-jobs` collects straight plane source segments, adds intersection/T-contact nodes without welding, and `cp-dap-topology` walks greedily CCW from the reverse ray until the start vertex is reached (`src/functions/dap-trace.lsp:163`, `src/functions/dap-topology.lsp`).
4. Per job, `cp-dap-trace-make` draws one closed clockwise `LWPOLYLINE` on `566_LOPDAP` ACI 3 and validates it by readback (`src/functions/dap-trace.lsp:219-261`).
5. If a ring is already present in prior results, `cp-dap-trace-taken` suppresses a rerun (`src/functions/dap-trace.lsp:207-218`); if a new entity fails coverage, `cp-dap-accept` removes only that owned new entity and optionally writes failure diagnostics (`src/functions/boundary-records.lsp:240-274`, `src/functions/dap-audit.lsp`).

## Key Abstractions

**Operation contract (`h566-op-*`):**
- Purpose: One user action with a uniform lifecycle.
- Examples: `src/actions/dongtk.lsp:7`, `src/actions/bocat.lsp:3`, `src/actions/danhcap.lsp:3`, `src/actions/boundary.lsp:31`.
- Pattern: capture locals → install `*error*` → save OSMODE/CMDECHO/CLAYER → read inputs from `*GUI-*` when `*GUI-FROM*` is set, otherwise prompt → validate → open own UNDO group → mutate → read back → close group → restore vars → print result. `h566-op-cpdgx` and `h566-op-bocat` preserve standalone bodies without a GUI caller.

**GUI request tuple:**
- Purpose: Decouple DCL callbacks from operation execution.
- Shape: `(page field action)` stored in `*GUI-REQ*`; `action` is one of `pick`, `field-clear`, `layers`, `clear`, `op`, `run`, `quad`.
- Locations: `src/screens/main.lsp:65`, dispatch at `src/screens/main.lsp:167-187`.

**Layer-field alist (`*GUI-LAY*`):**
- Purpose: One canonical in-memory selection per label.
- Shape: alist of `(display-label . "layer1,layer2")`; labels include `"Lý trình"`, `"Dóng TK"`, `"Text TK"`, `"Nối nét thấp"`, `"K98"`, `"Taluy"`, `"Đáy đắp"`, `"Bo K95"`.
- Helpers: `gui-lay-get`, `gui-lay-put`, `gui-lay-add`, `tb-lay-list`, `cp-gui-join`.

**Sample-row alist (`*GUI-ROWS*`):**
- Purpose: Keep the picked entity (not just its layer) so X calibration can be measured.
- Shape: alist of `(label . ENAME)`; validated live by `gui-src` (`src/screens/main.lsp:130-134`).

**Registration marker + XDATA schema `H566REG` V2:**
- Purpose: Durable ownership/provenance for generated markers and guides.
- Shape: `(1000 "V2") (1000 role) (1000 stag) (1000 sguide) (1000 olay) (1000 tlay) (1000 ident) (1010 top) (1010 bot) (1040 axis)`.
- Locations: `cp-reg-xdata` at `src/functions/registration-record.lsp:26-38`; readers `cp-reg-marks` (`registration-box.lsp:23`), `cp-reg-recs` (`station-resolve.lsp`), `cp-reg-com-data` (`registration-record.lsp:76`).

**Box/cell model (`bc-*`):**
- Purpose: Convert entity boxes into spatial cells and unions for source gathering, coverage, and seed/ownership tests.
- Examples: `bc-ent-box`, `bc-gather`, `bc-cells`, `bc-union`, `bc-cover`, `bc-map` in `src/functions/bocat-pack.lsp` and `bocat-records.lsp`.

**Geometry primitives (`cp-*`, `kg-*`, `tb-*`):**
- Purpose: Segment/chain/inside/hit/pocket math shared by CPDG, K98 and DAP.
- Examples: `cp-inside`, `cp-curve-segs`, `cp-bo-set`, `cp-pocket` in `src/functions/geometry-core.lsp` / `geometry-boundary.lsp`; `kg-chain`, `kg-keep` in `kg-chain.lsp`; `tb-segs`, `tb-chain-of` in `trim-select.lsp`.

**Job tuples:**
- Purpose: Precomputed output work for the boundary orchestrator.
- Examples: `cp-k98-jobs` (`src/functions/k98-layers.lsp:178`), `cp-k98-bot-jobs` (`:360`), `cp-dap-trace-jobs` (`src/functions/dap-trace.lsp:163`).
- Pattern: Each job encodes result layer/kind, seed or path, source records, and station ownership; `cp-bo-run` consumes them uniformly and chooses DAP vs `-BOUNDARY` execution.

**Owned UNDO group:**
- Purpose: Make one run atomic and avoid touching another command's group.
- Functions: `cp-undo-ready` and `cp-undo-close` (`src/actions/boundary.lsp:4-24`), reused by `dongtk`, `bienk98`, `danhcap`, `bocat`.
- Rule: Only a group this run opened is closed; a busy host is reported, never cancelled from an error handler.

## Entry Points

**`c:H566`:**
- Location: `src/screens/main.lsp:136`
- Triggers: User types `H566` after APPLOAD.
- Responsibilities: Seed input state, resolve legacy conflict, run the dialog loop, save settings on close/page change, dispatch requests.
- This is the only public `c:` command in the loaded manifest (verified by scanning all modules).

**Loader entry:**
- Location: `src/hoang_566.lsp:242` `(h566-loader-run)`
- Triggers: APPLOAD of `hoang_566.lsp`.
- Responsibilities: Resolve root, preflight manifest, load modules, print result.

**Operation functions (`h566-op-*`):**
- Locations: `src/actions/*.lsp`, `src/functions/csv-export.lsp:402`
- Triggers: `gui-op` route table (`src/screens/pld.lsp:56-65`), station page `op_dangky`, or direct call.
- GUI-invoked set: `giuak98`, `bienk98`, `morongbienk98`, `danhcap`, `cpdg`, `dongtk`, `bok98`, `bolopdap` (8 routes).
- Preserved non-GUI bodies: `h566-op-bocat` (`src/actions/bocat.lsp:3`), `h566-op-cpdgx` (`src/functions/csv-export.lsp:402`). Neither is referenced elsewhere in the loaded source.

**Guarded demo/self-test forms:**
- Locations: `trim-repair.lsp:32,169`, `lowline-run.lsp:193`, `kg-chain.lsp:164,271`, `station.lsp:56`, `geometry-core.lsp:73`, `geometry-zoom.lsp:265`, `boundary-records.lsp:377`, `csv-parse.lsp:179,274`, plus `gui-snap-once` at `csv-export.lsp:412`.
- Triggers: module load; failures print `<name> failed` to the command line.

**Unloaded legacy sample:**
- Location: `others/cdx.lsp`
- Trigger: Not in the manifest; defines `c:Cdx` and runs only if separately APPLOADed. It is not part of the tool architecture.

## Architectural Constraints

- **Threading:** Single-threaded AutoCAD evaluator. There is no async, no timer, no background worker. Long scans are synchronous; progress is printed with `cp-stage`/`h566-perf` (e.g. `src/actions/boundary.lsp`).
- **Global state:** All session state is module-level globals, dynamically scoped. Examples: `*GUI-LAY*`, `*GUI-ROWS*`, `*GUI-PAGE*`, `*GUI-REQ*`, `*GUI-FROM*`, `*GUI-WIN*`, `*GUI-ZONE*`, `*CPDG-RAD*`, `*CPDG-OFF*`, `*CPDG-TK-OFF*`, `*LT-KL*`, `*H566-MIG*`, `*CP-DAP-WHY*`, `*CP-DAP-GEOM*`, `*CP-DAP-GAP*`, `*CP-K98-WHY*`, `*LTQ-*`, `*cp-quiet*`, `*cp-in-err*`, `*error*`.
- **Symbol resolution:** Calls resolve at execution time; definitions may cross-reference later modules. Startup forms are the exception and force the manifest order.
- **No transactional load:** Module paths are preflighted, but a native load error mid-sequence leaves earlier definitions and side effects in the session; `*H566-LOAD-OK*` is set nil and there is no rollback (`src/hoang_566.lsp:162-175`).
- **Host dependency:** Requires AutoCAD with DCL, ActiveX/COM (`vl-load-com`), and the native commands `_.-BOUNDARY`, `UNDO`, `ZOOM`, `EXTEND`-style flows. `cp-bo-try` explicitly refuses when `COMMAND-S` is unavailable (`src/functions/geometry-boundary.lsp:334-337`).
- **Source/format constraints:** README requires each `.lsp` to be UTF-8 with exactly one BOM and CRLF newlines; files in the checkout carry a BOM. UI and operator messages are Vietnamese, with English comments and diagnostics mixed in.
- **Deployment layout:** `hoang_566.lsp` and `hoang_566.dcl` must sit together, with `utils/`, `inputs/`, `screens/`, `actions/`, `functions/` beside them. In this checkout that runtime tree is `src/`.
- **Drawing scope:** The tool operates on the already-open drawing only. It never opens or saves a drawing; its only external writes are user-chosen CSV files and optional DAP diagnostic temp files.
- **No version control:** The checkout has no `.git` directory and no package/build metadata.

## Anti-Patterns

### Monolithic operation/orchestrator functions

**What happens:** `cp-bo-run` spans 513 lines (`src/actions/boundary.lsp:31-544`) and several `h566-op-*` bodies exceed 100 lines with deep `cond` nesting (`src/actions/dongtk.lsp:7-128`, `src/actions/danhcap.lsp:3-215`).
**Why it's wrong:** A single edit to validation, ownership, or undo behavior requires reasoning about the whole lifecycle; branches share dozens of mutable locals.
**Do this instead:** Put new computation in a narrowly named `functions/` helper with explicit inputs/returns (for example `cp-dap-trace-make`, `cp-dap-accept`), and keep the operation body as a thin sequence of validated phases.

### Load-time side effects (guarded demos)

**What happens:** Eleven demo functions run at module load through `(if (vl-catch-all-error-p (vl-catch-all-apply 'demo nil)) ...)`.
**Why it's wrong:** Loading is not inert; a demo can print failures during APPLOAD, and any symbol it calls must already be defined, coupling manifest order to test code.
**Do this instead:** Keep a new pure helper's self-check as one guarded top-level form placed after its dependencies, or move checks to an external harness; do not add new startup calls that mutate drawing or user state.

### Cross-module global mutation without a single writer

**What happens:** Operations and screens assign `*GUI-FROM*`, `*GUI-WIN*`, `*GUI-ZONE*`, `*CPDG-OFF*`, `*CPDG-TK-OFF*`, `*LT-*` directly across many files (for example `src/actions/boundary.lsp:50`, `src/inputs/layers.lsp:49-52`, `src/screens/kl.lsp:83-84`).
**Why it's wrong:** A missed reset leaks scope into the next operation; save/rollback duplication is error-prone.
**Do this instead:** Route field writes through the existing setters (`gui-lay-put`, `gui-row-put`, `gui-snap-save` with explicit rollback) and reset all scope flags in the operation's `*error*` handler and normal exit, as `cp-bo-run` does.

### Duplicated undo/error boilerplate

**What happens:** Each operation hand-installs an `*error*` closure, saves OSMODE/CMDECHO/CLAYER, and closes its undo group with slightly different code (`src/actions/bocat.lsp:12-29`, `src/actions/dongtk.lsp:11-26`, `src/actions/danhcap.lsp:13-29`, `src/actions/boundary.lsp:48-88`).
**Why it's wrong:** Divergence in cleanup order is a latent source of stuck undo groups and unrestored system variables.
**Do this instead:** Reuse `cp-undo-ready`/`cp-undo-close` and follow the `cp-bo-run` cleanup shape; add a shared begin/restore helper only if a new operation must differ.

### Documentation drift treated as source of truth

**What happens:** `README.md` describes 525 defuns, a `scripts/` regression suite, and specific per-module line counts that do not match this checkout: the source has 557 defuns, no `scripts/` directory, and `trim-repair.lsp` is 448 lines (README says 407), `k98-side.lsp` 347 (153), `bienk98.lsp` 442 (248), among others. It also lists seven `gui-op` branches while `src/screens/pld.lsp:56-65` routes eight including `morongbienk98`.
**Why it's wrong:** Planning or review against the README's numbers will miss real code and reference nonexistent checks.
**Do this instead:** Treat `src/` as authoritative, use `*H566-MODULES*` for the module list, and re-measure line counts/defuns from the checkout before using README figures.

### Mixed naming ownership

**What happens:** Most helpers follow a module prefix, but some live in unexpected modules: `gui-stat-demo` in `src/screens/station.lsp`, `cp-gui-demo` in `src/functions/geometry-zoom.lsp`, `cpg-bind-demo`/`cpg-disk-demo` in `src/functions/csv-parse.lsp`, `cp-source-demo`/`cp-fix-demo` in `src/functions/boundary-records.lsp`, and `cp-gui-names` in `src/inputs/keys.lsp`.
**Why it's wrong:** Prefix-based navigation is the only module boundary, so misplacement costs discovery time.
**Do this instead:** Place new helpers by prefix and responsibility in `functions/`, and update `*H566-MODULES*` rather than appending unrelated code to a screen file.

## Error Handling

**Strategy:** Guard every native/host call, validate before mutating, own the undo group, verify output by readback, and never report success from the mere issuance of a command.

**Patterns:**
- `vl-catch-all-apply` around `load`, `command`, `ssget`, `entget`, `entmake`, `getvar`, file I/O, and ActiveX property access (for example `src/utils/entities.lsp:10-16`, `src/functions/geometry-boundary.lsp:347`, `src/functions/quantity-report.lsp:233-245`).
- Per-operation `*error*` rebinding: save the previous handler, restore system variables, close only the owned undo group, clear GUI scope, then restore the handler (`src/actions/boundary.lsp:48-88`).
- `h566-stop` is a hard stop for unreadable sources/geometry; it prints and calls `exit` (`src/utils/entities.lsp:21-23`). It is used where silently skipping a source would corrupt results.
- Output verification before success: `h566-tail` limits ownership to the post-run main-entity tail (`src/utils/entities.lsp:120-131`); `cp-bo-try` returns a negative count for canceled partial output; `cp-dap-trace-make`/`cp-dap-accept` delete and report rejected owned entities.
- Refusal-only defaults: missing layers, hidden sources, locked/frozen destinations, empty crossings, ambiguous station ownership, zero-area or self-intersecting rings all stop with a printed reason instead of guessing.
- CSV safety: layer names and text fields are checked for separators, quotes, newlines, and leading formula characters (`cpg-safe-lay` at `src/functions/csv-export.lsp:381-398`, `ltq-txt` at `src/functions/quantity-parse.lsp`).

## Cross-Cutting Concerns

**Logging:** No log file for normal operation. Status and phase timing go to the AutoCAD command line via `princ`, `cp-stage`, and `h566-perf` (`src/functions/lowline-run.lsp`). Failure-only DAP diagnostics can be written to a temp file created with `vl-filename-mktemp` (`src/functions/dap-audit.lsp:204-238`).

**Validation:** Two gates: input-shape validation (strings/lists/numbers, layer list normalization, snapshot schema) and drawing-eligibility validation (visible layer, unlocked/unfrozen destination, drawing space/layout, exact straight planar geometry, registration payload). Geometry validation is duplicated deliberately before and after computation-only reductions (`src/functions/quantity-shapes.lsp`).

**Authentication / authorization:** Not applicable; this is a local CAD add-in with no network or user accounts. The trust boundary is AutoCAD's `SECURELOAD`/`TRUSTEDPATHS`, which the loader deliberately does not change (`src/hoang_566.lsp:12-24`).

**Persistence:** Session settings are data-only in `H566_GUI_SETTINGS_V1`; registration provenance is XDATA on owned entities (`H566REG` V2); no separate database or config file is used. `*H566-LOAD-ROOT*` is user-set in-session and never written by the tool.

**Localization:** Vietnamese is the operator-facing language in dialog labels, prompts, and status text. There is no locale framework or message catalog; strings are inline.

---

*Architecture analysis: 2026-10-31*
