# Codebase Structure

**Analysis Date:** 2026-10-31

## Directory Layout

```text
autolisp/                           repo root (no .git, no package/build metadata)
├── README.md                       operator/status document (Vietnamese; partly stale)
├── docs/
│   └── autolisp.md                 accumulated AutoLISP failure log (Vietnamese)
├── others/
│   └── cdx.lsp                     unloaded legacy sample; defines c:Cdx
├── src/                            runtime tree loaded by APPLOAD
│   ├── hoang_566.lsp               entry: loader + 46-module manifest (242 lines)
│   ├── hoang_566.dcl               five DCL dialog definitions (417 lines)
│   ├── utils/
│   │   └── entities.lsp            shared entity/COM readers, vector math (186)
│   ├── inputs/
│   │   ├── keys.lsp                key registries, alist field accessors (108)
│   │   ├── layers.lsp              field pick/add/clear transactions (161)
│   │   └── region.lsp              zoom + native Crossing capture (90)
│   ├── screens/
│   │   ├── main.lsp                c:H566, DCL path, dialog/request loop (194)
│   │   ├── station.lsp             station page + X/TK calibration (188)
│   │   ├── pld.lsp                 drawing page + gui-op dispatch (77)
│   │   ├── kl.lsp                  quantity page + run/quad entry (156)
│   │   ├── layers.lsp              layer-list subdialog loop (136)
│   │   ├── conflict.lsp            legacy settings conflict dialog (109)
│   │   └── snapshot.lsp            H566_GUI_SETTINGS_V1 persistence (248)
│   ├── actions/
│   │   ├── giuak98.lsp             h566-op-giuak98 (257)
│   │   ├── bienk98.lsp             kb-extend-run + biên K98 wrappers (442)
│   │   ├── danhcap.lsp             h566-op-danhcap low-line path (215)
│   │   ├── bocat.lsp               h566-op-bocat standalone body (177)
│   │   ├── dongtk.lsp              h566-op-dongtk guide drawing (128)
│   │   └── boundary.lsp            cp-bo-run + CPDG/K98/DAP wrappers (552)
│   └── functions/
│       ├── trim-select.lsp         line selection and chain split (396)
│       ├── trim-weld.lsp           weld/path helpers (390)
│       ├── trim-repair.lsp         layer repair, list parsing, demos (448)
│       ├── lowline-run.lsp         low-line traversal + timing (245)
│       ├── k98-side.lsp            K98 bottom extension (347)
│       ├── bocat-pack.lsp          box packing/cells/union (268)
│       ├── bocat-records.lsp       box records and gathering (210)
│       ├── kg-chain.lsp            chain geometry, lower end, keep (315)
│       ├── registration-record.lsp H566REG app/XData schema (104)
│       ├── registration-box.lsp    marker scan/create/index (380)
│       ├── registration-one.lsp    single-pair marker creation (148)
│       ├── quantity-parse.lsp      CSV text helpers + shape parse (246)
│       ├── quantity-shapes.lsp     closed-shape validation (181)
│       ├── quantity-rows.lsp       station rows/bindings/line build (384)
│       ├── quantity-report.lsp     X/H report + CSV write (258)
│       ├── geometry-core.lsp       inside/hit/seeds/visibility gates (362)
│       ├── geometry-boundary.lsp   pockets, boundary set, -BOUNDARY (380)
│       ├── geometry-zoom.lsp       zoom/view save/restore, stages (270)
│       ├── station-roles.lsp       U/K98 role item filtering (250)
│       ├── k98-class.lsp           K98 cell/classification (166)
│       ├── station-resolve.lsp     station↔guide resolution (359)
│       ├── k98-layers.lsp          registered dóng rows, K98 jobs (397)
│       ├── dap-jobs.lsp            DAP point/job helpers, audits (396)
│       ├── dap-audit.lsp           failure-only DAP diagnostics (331)
│       ├── boundary-records.lsp    pre-run snapshots, acceptance (399)
│       ├── dap-topology.lsp        CCW greedy walk, anchor/Taluy (136)
│       ├── dap-trace.lsp           noding, jobs, make/readback (261)
│       ├── csv-parse.lsp           CSV/station/number parsing (391)
│       └── csv-export.lsp          CPDG CSV export + CPDGX (412)
└── .planning/
    ├── config.json                 GSD configuration (not runtime input)
    └── codebase/                   generated mapper documents
```

Line counts above are measured from this checkout and are informational; `README.md` uses a different, older baseline.

## Directory Purposes

**`src/`:**
- Purpose: The complete APPLOAD runtime tree. `src/hoang_566.lsp` expects its modules relative to its own folder, so this directory is what gets copied to an install root such as `C:/h566/`.
- Contains: Entry, DCL, and all 46 loadable `.lsp` modules.
- Key files: `src/hoang_566.lsp`, `src/hoang_566.dcl`.

**`src/utils/`:**
- Purpose: Lowest-level shared runtime, loaded first.
- Contains: Entity/COM field reads, polyline vertex extraction, entity-tail ownership, vector math, layer/visibility rules, output retag.
- Key files: `src/utils/entities.lsp`.

**`src/inputs/`:**
- Purpose: The UI input model and capture mechanics.
- Contains: Key registries, `*GUI-LAY*`/`*GUI-ROWS*` accessors, field pick transactions, layer subdialog data operations, zoom+Crossing capture, filtered zone selection.
- Key files: `src/inputs/keys.lsp`, `src/inputs/layers.lsp`, `src/inputs/region.lsp`.

**`src/screens/`:**
- Purpose: Dialog definitions usage, page coordination, command loop, persistence.
- Contains: `c:H566`, `gui-show`, page fill/action tables, conflict dialog, snapshot schema.
- Key files: `src/screens/main.lsp`, `src/screens/snapshot.lsp`.

**`src/actions/`:**
- Purpose: One file per user operation body.
- Contains: `h566-op-*` functions with prompts, scope capture, error handling, undo group, result reporting.
- Key files: `src/actions/boundary.lsp` (largest, shared orchestrator), `src/actions/dongtk.lsp` (clean example of the operation contract).

**`src/functions/`:**
- Purpose: Reusable domain pipelines and helpers grouped by prefix.
- Contains: Trim/weld, low-line, K98, bocat, registration, station resolution, DAP, quantity, CSV.
- Key files: `src/functions/geometry-boundary.lsp`, `src/functions/dap-trace.lsp`, `src/functions/csv-export.lsp`.

**`docs/`:**
- Purpose: Human notes, not loaded by any code.
- Contains: `docs/autolisp.md`, a short Vietnamese list of recurring failure modes and guard rules.

**`others/`:**
- Purpose: Unrelated/unloaded material kept in the repo.
- Contains: `others/cdx.lsp`, a downloaded legacy LISP with `c:Cdx`; it is not referenced by the manifest and is not part of the tool.

**`.planning/`:**
- Purpose: GSD planning/config output.
- Contains: `.planning/config.json` and `.planning/codebase/*.md`. Not read by the AutoLISP runtime.

## Key File Locations

**Entry Points:**
- `src/hoang_566.lsp`: APPLOAD entry, root discovery, manifest, preflight, sequential load.
- `src/hoang_566.lsp:136`: start of the `*H566-MODULES*` manifest (46 entries, lines 195-240), followed by `(h566-loader-run)` at line 242.
- `src/screens/main.lsp:136`: `c:H566`, the only public command in loaded source.
- `src/screens/pld.lsp:31`: `gui-op`, the drawing-operation route table.
- `src/screens/station.lsp:60`: station page action table (`op_dangky` → `giuak98`).
- `src/screens/kl.lsp:122` and `:45`: KL page `Tính` and `Quét X/cao độ` entries.
- `src/functions/csv-export.lsp:402`: `h566-op-cpdgx`, preserved standalone export body (no caller).
- `src/actions/bocat.lsp:3`: `h566-op-bocat`, preserved standalone body (no caller).

**Configuration / Resources:**
- `src/hoang_566.dcl`: `station_gui` (line 1), `kcs_gui` (142), `lt_gui` (293), `layers_gui` (350), `common_conflict` (385).
- `src/screens/main.lsp:12`: `gui-path`, DCL location resolution.
- `src/screens/snapshot.lsp:38`: `gui-snap-save` (env store write).
- `src/screens/snapshot.lsp:138`: `gui-snap-load` (validated env store read).
- `src/screens/snapshot.lsp:83`: `gui-snap-ok`, schema enforcement.

**Core Logic:**
- `src/utils/entities.lsp:62`: `h566-read`, the one DXF-code field reader.
- `src/utils/entities.lsp:172`: `cp-source-visible-p`, source eligibility gate.
- `src/utils/entities.lsp:182`: `h566-retag`, the one output layer/color setter.
- `src/actions/boundary.lsp:31`: `cp-bo-run`, shared CPDG/K98/DAP lifecycle.
- `src/functions/geometry-boundary.lsp:331`: `cp-bo-try`, one native `-BOUNDARY` request with tail readback.
- `src/functions/dap-trace.lsp:219`: `cp-dap-trace-make`, `entmake` ring + verification.
- `src/functions/boundary-records.lsp:240`: `cp-dap-accept`, owned-new-entity acceptance/cleanup.
- `src/functions/registration-record.lsp:12`: `cp-reg-app` / `cp-reg-xdata`, XData schema.
- `src/functions/csv-export.lsp:17`: `cpg-export`, registered-guide CSV export.
- `src/functions/quantity-report.lsp:6`: `ltq-report`, X/height CSV export.

**Testing / Validation:**
- No test directory, test runner config, or test file exists in this checkout.
- Self-checks live inline as guarded top-level demo forms: `src/functions/trim-repair.lsp:32,169`, `src/functions/lowline-run.lsp:193`, `src/functions/kg-chain.lsp:164,271`, `src/screens/station.lsp:56`, `src/functions/geometry-core.lsp:73`, `src/functions/geometry-zoom.lsp:265`, `src/functions/boundary-records.lsp:377`, `src/functions/csv-parse.lsp:179,274`.
- `README.md` references `scripts/check_*.py` regression suites; that directory is absent from this checkout, so those commands cannot be run here.

## Module Manifest Order

The order in `src/hoang_566.lsp:195-240` is load order and matters for startup forms. Do not reorder casually.

| # | File | Group |
|---:|------|-------|
| 1 | `src/utils/entities.lsp` | shared readers |
| 2 | `src/functions/trim-select.lsp` | trim/weld |
| 3 | `src/functions/trim-weld.lsp` | trim/weld |
| 4 | `src/functions/trim-repair.lsp` | trim/weld (startup demos) |
| 5 | `src/functions/lowline-run.lsp` | low-line (startup demo) |
| 6 | `src/actions/danhcap.lsp` | action |
| 7 | `src/functions/k98-side.lsp` | K98 side |
| 8 | `src/actions/bienk98.lsp` | action |
| 9 | `src/functions/bocat-pack.lsp` | box packing |
| 10 | `src/functions/bocat-records.lsp` | box records |
| 11 | `src/actions/bocat.lsp` | action (standalone) |
| 12 | `src/functions/kg-chain.lsp` | chain geometry (startup demos) |
| 13 | `src/functions/registration-record.lsp` | registration |
| 14 | `src/functions/registration-box.lsp` | registration |
| 15 | `src/functions/registration-one.lsp` | registration |
| 16 | `src/actions/giuak98.lsp` | action |
| 17 | `src/inputs/keys.lsp` | input model |
| 18 | `src/inputs/layers.lsp` | input model |
| 19 | `src/inputs/region.lsp` | input model |
| 20 | `src/screens/main.lsp` | GUI shell |
| 21 | `src/screens/station.lsp` | page (startup demo) |
| 22 | `src/screens/pld.lsp` | page |
| 23 | `src/screens/kl.lsp` | page |
| 24 | `src/screens/layers.lsp` | subdialog |
| 25 | `src/screens/conflict.lsp` | migration |
| 26 | `src/screens/snapshot.lsp` | persistence |
| 27 | `src/functions/quantity-parse.lsp` | quantity |
| 28 | `src/functions/quantity-shapes.lsp` | quantity |
| 29 | `src/functions/quantity-rows.lsp` | quantity |
| 30 | `src/functions/quantity-report.lsp` | quantity/report |
| 31 | `src/functions/geometry-core.lsp` | geometry (startup demo) |
| 32 | `src/functions/geometry-boundary.lsp` | geometry/boundary |
| 33 | `src/functions/geometry-zoom.lsp` | geometry/view (startup form + demo) |
| 34 | `src/functions/station-roles.lsp` | station roles |
| 35 | `src/functions/k98-class.lsp` | K98 classification |
| 36 | `src/functions/station-resolve.lsp` | station resolution |
| 37 | `src/functions/k98-layers.lsp` | K98 layers/jobs |
| 38 | `src/actions/dongtk.lsp` | action |
| 39 | `src/functions/dap-jobs.lsp` | DAP jobs |
| 40 | `src/functions/dap-audit.lsp` | DAP diagnostics |
| 41 | `src/functions/boundary-records.lsp` | output validation (startup demo) |
| 42 | `src/functions/dap-topology.lsp` | DAP walk |
| 43 | `src/functions/dap-trace.lsp` | DAP graph/make |
| 44 | `src/actions/boundary.lsp` | boundary orchestrator/actions |
| 45 | `src/functions/csv-parse.lsp` | CSV parse (startup demos) |
| 46 | `src/functions/csv-export.lsp` | CSV export + final startup form |

## Naming Conventions

**Files:**
- Lowercase kebab-case with `.lsp`: `geometry-boundary.lsp`, `dap-topology.lsp`.
- Group by role: `trim-*`, `k98-*`, `bocat-*`, `quantity-*`, `dap-*`, `csv-*`.
- `hoang_566.lsp` and `hoang_566.dcl` are the fixed entry/resource names.

**Functions:**
- Kebab-case, always prefixed by the owning family:
  - `h566-loader-*` loader (`src/hoang_566.lsp`)
  - `h566-*` shared entity/COM adapter and operation bodies
  - `h566-op-*` user operations
  - `gui-*` / `lt-gui-*` GUI coordination and page logic
  - `cp-*` CPDG/boundary core; narrower: `cp-reg-*` registration, `cp-dap-*` DAP, `cp-k98-*` K98, `cp-st-*`/`cp-station` helpers, `cp-u-*`/`cp-bo-*` boundary/seed
  - `bc-*` box/cell records and packing
  - `tb-*` trim/weld/low-line path
  - `kb-*` K98 side extension
  - `kg-*` chain geometry and calibration
  - `ltq-*` quantity report; `cpg-*` CPDG CSV/parse
- Predicates end in `-p`: `cp-lay-visible-p`, `h566-radius-p`, `tb-closed-p`, `bc-keep-p`.
- Reader/getter names are short and verb-like: `h566-read`, `gui-lay-get`, `cp-reg-marks`.
- Global/session variables are wrapped in asterisks: `*GUI-LAY*`, `*GUI-ROWS*`, `*GUI-REQ*`, `*CPDG-RAD*`, `*H566-MODULES*`, `*error*`.

**DCL keys:**
- `tab_*` page tabs; `f_*` field pick; `c_*` field clear; `v_*` value display; `op_*` operation buttons; plus `run`, `clear_all`, `close`, `layers`, `remove`, `add`, `clear`, `use_pld`, `use_lt`, `cancel`.
- Dialog IDs: `station_gui`, `kcs_gui`, `lt_gui`, `layers_gui`, `common_conflict`.

**Operator-facing strings:**
- Vietnamese prompts/labels/status; diagnostics and code comments mix Vietnamese and English. Preserve the existing language when modifying a surface.

**Module layout inside a file:**
- Section banners use `;; ---` lines at the top of legacy modules.
- Related defuns are grouped, with one trailing top-level guarded demo form when the file contains pure logic.

## Where to Add New Code

**New drawing operation:**
- Implementation: create `src/actions/<name>.lsp` defining `h566-op-<name>` and follow the contract in `src/actions/dongtk.lsp` (install `*error*`, save/restore OSMODE/CMDECHO/CLAYER, honor `*GUI-FROM*`/`*GUI-WIN*`/`*GUI-ZONE*`, open/close only an owned UNDO group, verify readback, print status).
- Routing: add an `action_tile` entry in `src/screens/pld.lsp:3-17` and add the key to the allowed list plus `cond` in `gui-op` (`src/screens/pld.lsp:31-65`); for a station-page action use `station-gui-actions` instead (`src/screens/station.lsp:60-70`).
- Registration in the loader: append `"actions/<name>.lsp"` to `*H566-MODULES*` in `src/hoang_566.lsp:194-240`, after every module whose startup forms it depends on. Add the matching DCL button in `src/hoang_566.dcl` under the appropriate dialog.
- Tests: add a guarded self-check only for pure helpers; keep it after definitions it calls.

**New domain helper / pipeline:**
- Implementation: create `src/functions/<prefix>-<topic>.lsp` with a unique prefix consistent with the family (`dap-`, `cp-dap-`, `cp-k98-`, `ltq-`, `cpg-`, `bc-`, `kg-`, `tb-`, `kb-`).
- Manifest: add to `*H566-MODULES*` before any module whose startup form calls it.
- Shared primitives: put entity/COM access in `src/utils/entities.lsp` only if it is truly cross-domain; it must remain first in the manifest.

**New dialog page:**
- DCL: add a dialog to `src/hoang_566.dcl` and a fill/action pair `<page>-gui-fill` / `<page>-gui-actions` in `src/screens/`.
- Routing: extend the `cond` in `gui-show` (`src/screens/main.lsp:103-118`), the page whitelist in `gui-page` (`:70-76`), the default-page check in `c:H566` (`:156-157`), and the `"page"` value whitelist in `gui-snap-ok` (`src/screens/snapshot.lsp:122-125`).
- Load order: place the new screen module after `src/screens/main.lsp` in the manifest.

**New persistent field:**
- Simple layer-list field: add its label to `gui-common-keys` and, if single-layer, `gui-text-keys` (`src/inputs/keys.lsp:3-11`); `gui-snap-save`/`gui-snap-ok` handle common keys automatically.
- New value shape: add explicit branches in `gui-snap-save` (`src/screens/snapshot.lsp:38-79`) and `gui-snap-ok` (`:83-133`), plus restore logic in `gui-snap-load` (`:138-192`). Only bump `h566-ver` if legacy migration semantics change.
- UI: add the DCL row, fill call, clear/pick callbacks, and invalidation rules for any calibration scalar (mirror `src/inputs/layers.lsp:48-53`).

**New CSV column or report:**
- X/height report: extend `ltq-report` header/row assembly and cell formatting in `src/functions/quantity-report.lsp` (header around lines 205-213, rows 215-217, write block 232-252).
- Area report: extend the header and row construction in `cpg-export` (`src/functions/csv-export.lsp:280-368`).
- Always pass values through `cpg-csv`/`ltq-csv` and sanitize any layer/text input with `cpg-safe-lay`/`ltq-txt`.

**New shared geometry test:**
- Implementation: add to the owning `functions/` family; reuse `cp-inside`, `cp-hit`, `cp-curve-segs`, `bc-union`, `bc-cover` rather than re-deriving point/segment math.
- Preserve the two-gate rule: validate raw geometry, reduce, then validate the reduced form again (see `src/functions/quantity-shapes.lsp`).

**New tests/harness:**
- There is no test directory in this checkout. If reintroducing offline checks, create a `scripts/` directory at repo root and keep test code out of `src/`, so it is never loaded by APPLOAD. The README's referenced `scripts/check_cpdg_boundary.py`, `check_kl_export.py`, `check_low_line.py`, `check_h566_activex.py`, and `check_h566_registration_perf.py` do not exist here.

## Special Directories

**`.planning/`:**
- Purpose: GSD planning/config and generated codebase maps.
- Generated: Partly (`codebase/`); `config.json` is hand/config-managed.
- Committed: Repository-specific; this checkout has no `.git`.

**`docs/`:**
- Purpose: Human error log.
- Generated: No.
- Committed: Yes (present in checkout).

**`others/`:**
- Purpose: Archive of unrelated legacy LISP (`others/cdx.lsp`, defines `c:Cdx`).
- Generated: No.
- Committed: Yes.
- Rule: never add it to `*H566-MODULES*`; it is outside the tool's command contract.

**`.planning/codebase/`:**
- Purpose: Mapper output consumed by planning/execution commands.
- Generated: Yes.
- Committed: Per GSD config (`commit_docs`).

## Deployment Layout

`README.md` instructs copying the runtime tree so that the entry and DCL sit next to the module folders:

```text
<install-root>/            e.g. C:/h566/
├── hoang_566.lsp
├── hoang_566.dcl
├── utils/
├── inputs/
├── screens/
├── actions/
└── functions/
```

In this repository that content lives under `src/`; APPLOAD targets `src/hoang_566.lsp`, or the equivalent file after copying. The loader resolves modules relative to the folder holding the entry, and the DCL must remain beside it (`src/screens/main.lsp:12-59`). Use `*H566-LOAD-ROOT*` when support paths and APPLOAD history do not identify the folder.

---

*Structure analysis: 2026-10-31*
