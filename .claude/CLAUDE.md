<!-- GSD:project-start source:PROJECT.md -->

## Project

**H566 AutoLISP KCS Tool**

H566 là bộ công cụ AutoLISP/DCL chạy trong AutoCAD trên Windows, phục vụ xử lý hình học bản vẽ mặt cắt, đăng ký lý trình và xuất dữ liệu khối lượng. Công cụ được nạp qua `src/hoang_566.lsp` và thao tác qua lệnh công khai `H566`. Đợt công việc này chỉ tập trung sửa lỗi nối nét thấp đã được người dùng báo, không xây dựng lại ứng dụng.

**Core Value:** Nét kết quả phải bám đúng đường nguồn liên thông và không tự nối tắt qua khoảng hở không hợp lệ, đồng thời bảo toàn bản vẽ nguồn và khả năng hoàn tác.

### Constraints

- **Runtime**: AutoLISP/DCL và API AutoCAD hiện có trên Windows; phiên bản AutoCAD chưa được xác nhận.
- **Compatibility**: Giữ entry APPLOAD, manifest module và lệnh công khai `H566`; không thêm một lệnh công khai thay thế để né luồng lỗi.
- **Source format**: Giữ UTF-8 với đúng một BOM và CRLF cho các file LSP/DCL được sửa.
- **Geometry**: Tôn trọng kết nối hình học và dung sai có cơ sở; không tăng dung sai mù quáng hoặc tạo cạnh bắc qua khoảng hở để che lỗi.
- **Drawing safety**: Không sửa/xóa nguồn, không tự lưu DWG, giữ layer hiện hành và sở hữu đúng nhóm Undo của lần chạy.
- **Verification**: Bắt buộc chạy unit test bằng AutoLISP (`.lsp`) trực tiếp trên AutoCAD desktop với bản vẽ thực, đúng ca người dùng báo trước khi kết luận hoàn tất; tuân thủ mục kiểm thử bắt buộc trong `AGENTS.md` / `CLAUDE.md` ở gốc dự án. Được phép tạo file test `.lsp` trong thư mục `test/` để verify trên AutoCAD thật; không viết/chạy unit test bằng Python hay ngôn ngữ khác; không test trực tiếp trên GUI `H566` (GUI chỉ để người dùng thao tác). Không tạo, chạy hoặc sửa mock/stub/fake-runtime test hay harness/fixture mô phỏng AutoCAD; Core Console không thay thế được test desktop. Nếu chưa test được, phải báo rõ “Chưa xác minh trực tiếp trên AutoCAD”, không báo đã sửa xong.
- **Scope**: Sửa đúng nguyên nhân gốc với diff nhỏ nhất đủ đúng; không mở rộng thành đợt refactor toàn bộ công cụ.

<!-- GSD:project-end -->

<!-- GSD:stack-start source:codebase/STACK.md -->

## Technology Stack

## Languages

- AutoLISP (AutoCAD Visual LISP) — 47 `.lsp` files under `src/`, about 12,913 lines including the DCL file. The entry point `src/hoang_566.lsp` (242 lines) loads 46 ordered modules declared in `*H566-MODULES*`.
- DCL (AutoCAD Dialog Control Language) — `src/hoang_566.dcl` (417 lines), defining five dialogs: `station_gui`, `kcs_gui`, `lt_gui`, `layers_gui`, `common_conflict`.
- Python 3 — referenced only for offline regression checkers in `README.md`; no `.py` files exist in this checkout (see "Tooling Not Present").
- AutoLISP (legacy, third-party) — `others/cdx.lsp` (149 lines), a standalone script credited to cadviet.com. It is not in `*H566-MODULES*`, is not referenced anywhere else, and defines its own `c:Cdx` command if loaded.
- All `src/` files are UTF-8 with BOM and CRLF line endings (verified on `src/hoang_566.lsp`, `src/hoang_566.dcl`, `src/utils/entities.lsp`).
- `others/cdx.lsp` is ASCII with CRLF.
- `README.md` documents BOM/CRLF as a requirement for Vietnamese text to display correctly in AutoCAD: "mỗi LSP có đúng một BOM, newline CRLF".

## Runtime

- Autodesk AutoCAD desktop (full AutoLISP/Visual LISP runtime) on Windows. No version is pinned in code or docs; version is **unknown/not detected**.
- Features used that constrain the host:
- Not applicable. No `package.json`, `pyproject.toml`, `uv.lock`, `requirements.txt`, or any manifest exists in this repository.
- No lockfile.

## Frameworks

- AutoLISP + DCL — application structure is a single `c:H566` command (`src/screens/main.lsp:136`) driving three tabbed DCL dialog pages.
- AutoCAD ActiveX object model — object reading and edits through `vlax-ename->vla-object`, `vla-get-*`, `vla-put-*`; `vla-StartUndoMark`/`vla-EndUndoMark` on the active document in `src/functions/geometry-zoom.lsp:26-33`.
- Native entity API — `entmake`, `entget`, `entmod`, `entdel`, `entlast`, `entnext`, `ssget`, `ssname`, `ssmemb`, `tblsearch`, `regapp`.
- No test framework or test files are present in this checkout.
- `README.md` documents five offline regression scripts (`scripts/check_cpdg_boundary.py`, `scripts/check_kl_export.py`, `scripts/check_low_line.py`, `scripts/check_h566_activex.py`, `scripts/check_h566_registration_perf.py`) run through `uv`. The `scripts/` directory does not exist here.
- `.planning/config.json` sets `"test_command": "PYTHONUTF8=1 uv run python -m pytest -q --tb=short"`; this is GSD tooling configuration, not an application test harness, and no pytest suite exists in the tree.
- No build step. Deployment is copying the tree into an install folder (documented default `C:/h566/`) and loading `src/hoang_566.lsp` with AutoCAD's `APPLOAD`.
- Loader resolves its root from `*H566-LOAD-ROOT*`, then support search path and APPLOAD history, then `C:/h566/` (`src/hoang_566.lsp:118-143`).

## Key Dependencies

- AutoCAD AutoLISP interpreter and DCL runtime — required to load or run anything.
- ActiveX/COM support (`vl-load-com`) — required by `src/utils/entities.lsp:1`, `src/functions/geometry-zoom.lsp`, `src/functions/registration-record.lsp:77`, and others.
- `src/hoang_566.dcl` must sit beside the entry file; `gui-path` searches `C:/h566/hoang_566.dcl`, then the entry's directory, then APPLOAD history (`src/screens/main.lsp:12-59`).
- Windows registry read-only: APPLOAD history under `HKEY_CURRENT_USER\<vlax-product-key>\Profiles\<CPROFILE>\Dialogs\Appload\History` (`src/hoang_566.lsp:98-116`, `src/screens/main.lsp:27-52`); locale separators from `HKEY_CURRENT_USER\Control Panel\International` (`src/functions/csv-export.lsp:319-320`, `src/functions/quantity-report.lsp:22-23`).
- Environment store `H566_GUI_SETTINGS_V1` via `setenv`/`getenv` (`src/screens/snapshot.lsp:70`, `:139`).
- File dialogs and text-file I/O: `getfiled`, `open`, `write-line`, `close` (`src/functions/csv-export.lsp:337-361`, `src/functions/quantity-report.lsp:220-245`); temp path resolution `TEMP` → `TMP` → `DWGPREFIX` with `vl-filename-mktemp` (`src/functions/dap-audit.lsp:197-204`).
- AutoCAD commands invoked from LISP: `_.UNDO`/`_.U`, `_.ZOOM`, `_.LAYER`/`_.-LAYER`, `_.LAYERP`, `_.-BOUNDARY` (`src/actions/bocat.lsp`, `src/actions/danhcap.lsp`, `src/functions/geometry-zoom.lsp`, `src/functions/bocat-records.lsp`).
- XDATA application ID `H566REG` created with `regapp` and stored on output entities (`src/functions/registration-record.lsp:3-27`).
- Output layer names: `H566_BO`, `H566_VONGTRON`, `H566_LYTRINH`, `H566_DONGTK`, `H566_DONG`, `H566_DIEMBO`, `H566_BIENK98`, `566_CPDG_LDXKC`, `566_CPDG_TC`, `566_CPDG_OFF`, `566_K98_LDXKC`, `566_K98_TC`, `566_LOPDAP` (see `src/utils/entities.lsp:134-139`, `src/functions/dap-trace.lsp:168-170`).
- GUI snapshot schema version `h566-ver` 1 inside `H566_GUI_SETTINGS_V1`.

## Configuration

- `*H566-LOAD-ROOT*` — optional AutoLISP global set by the user before APPLOAD; overrides module-root discovery. Not persisted by the loader.
- `*H566-MODULES*` — ordered manifest of 46 module paths, defined in `src/hoang_566.lsp:194-240`.
- `H566_GUI_SETTINGS_V1` — data-only AutoLISP list stored via `setenv`; written on dialog close/page change/accepted registration (`src/screens/snapshot.lsp:38-79`), read once per session by `gui-snap-once` (`:196-203`). Cross-session persistence is host behavior and is **not verified** in this checkout.
- No `.env` file, no secrets, and no application config files exist. `.planning/config.json` is the GSD workflow config for the agent tooling, not runtime configuration.
- No build configuration. Installation layout is documented in `README.md:147-170`: entry file, DCL, and the module subdirectories `utils/`, `inputs/`, `screens/`, `actions/`, `functions/` copied together under one root.

## Platform Requirements

- Windows (registry keys, drive-letter paths, case-insensitive path de-duplication in `src/hoang_566.lsp:40-42`).
- AutoCAD with DCL and ActiveX available.
- If offline checker scripts are needed, Python 3 plus `uv` (documented in `README.md`); not shipped here.
- Same AutoCAD desktop host. The code never opens, creates, or saves a drawing on disk (`src/screens/main.lsp:6-7`); it operates on the already-open drawing and exports CSV/TXT files only when the user chooses a path.
- `SECURELOAD`/`TRUSTEDPATHS` are not modified by the code; trust prompts for modules outside trusted paths are a manual host policy decision (`README.md:195-201`, `src/hoang_566.lsp:12-24`).

## Tooling Not Present

- `scripts/` directory and all `check_*.py` regression scripts referenced by `README.md`.
- Any pytest suite implied by `.planning/config.json`.
- Git was initialized after the codebase map was written. Historical commit hashes cited in `README.md` are not guaranteed to exist in this repository.

<!-- GSD:stack-end -->

<!-- GSD:conventions-start source:CONVENTIONS.md -->

## Conventions

## Scope

## Naming Patterns

- Lowercase kebab-case feature names: `quantity-parse.lsp`, `k98-layers.lsp`, `bocat-pack.lsp`, `dap-topology.lsp`.
- Directory encodes the module role: `inputs/`, `screens/`, `actions/`, `functions/`, `utils/`.
- Entry point and dialog keep the product name: `src/hoang_566.lsp`, `src/hoang_566.dcl`; they must stay next to each other.
- One feature module per file; file name rarely matches a single function name.
- Kebab-case with a subsystem prefix that acts as a namespace. Prefixes observed:

| Prefix | Owner area | Examples |
|---|---|---|
| `h566-` | loader, shared entity I/O, action entry points | `h566-loader-run`, `h566-read`, `h566-op-cpdg` |
| `cp-` | boundary/CPDG pipeline, geometry, DAP, registration, view | `cp-bo-run`, `cp-dap-trace-walk`, `cp-reg-recs`, `cp-undo-close` |
| `tb-` | trim / weld / low-line | `tb-weld`, `tb-line-data`, `tb-low-demo` |
| `kb-` | K98 side extension | `kb-extend-run` |
| `bc-` | box record gathering and cut packing | `bc-records`, `bc-pack`, `bc-union` |
| `cpg-` | CPDG/CSV parse and export | `cpg-export`, `cpg-csv`, `cpg-bind-demo` |
| `ltq-` | quantity (Khối lượng) read-only pipeline | `ltq-report`, `ltq-shape`, `ltq-sts` |
| `lt-` | KL GUI page | `lt-gui-seed`, `lt-gui-run` |
| `gui-` | dialog plumbing, tabs, snapshot | `gui-request`, `gui-path`, `gui-snap-save` |
| `kg-` | GIUAK98 | `kg-segs`, `kg-text-x` |
- Predicates end in `-p`: `h566-live-p`, `cp-lay-visible-p`, `tb-blocked-p`, `cp-dap-trace-simple-p`.
- Self-checks end in `-demo`: `tb-weld-demo`, `cp-fix-demo`, `gui-stat-demo` (12 total).
- GUI operation entry points are `h566-op-<slug>`: `h566-op-giuak98`, `h566-op-bienk98`,
- Loader helpers use an explicit `h566-loader-*` namespace: `h566-loader-text-p`,
- Global/session state is wrapped in asterisks: `*GUI-LAY*`, `*GUI-ROWS*`, `*CPDG-RAD*`,
- Most globals are uppercase, but a minority are lowercase (`*cp-quiet*`, `*cp-in-err*`,
- Locals are short lowercase abbreviations declared after `/` in the parameter list:
- Long orchestrators declare many locals, one per concept, wrapped over multiple lines;
- Loop counters are single letters (`i`, `n`, `s`, `e`); collection results are `out`, `acc`,
- Lowercase snake_case with a role prefix: `tab_station`, `tab_pld`, `tab_kl`,
- Dialog names are `<purpose>_gui` (`kcs_gui`, `lt_gui`, `layers_gui`, `station_gui`),
- Entity field reads return a DXF-style assoc list: `((8 . "LAYER") (10 1.0 2.0 0.0))`,
- Record tuples are plain lists indexed with `nth`; their layout is documented in the
- Points are `(x y z)`; boxes are `(x0 y0 x1 y1)`; units are metres with Z `0.0` for 2D work.
- Status tuples are `("ok" payload)` / `("err" message)`; ownership tuples are

## Code Style

- Two-space indentation. No tabs and no trailing whitespace anywhere in `src/`
- CRLF line endings and a UTF-8 BOM at the start of every `src/` `.lsp` and `.dcl` file.
- Long lines are accepted rather than wrapped aggressively; the longest observed line is
- Two closing-parenthesis styles coexist and are mixed even inside one project:
- `cond` clause style is likewise mixed: 73 spaced clauses (`( (test) body )`) and
- Blank line at end of file is common (`actions/bocat.lsp`, `actions/giuak98.lsp`,
- No linter, formatter, editorconfig, or CI config exists. Formatting is enforced only by
- `README.md:225-236,313-319` requires preserving original source strings, comments,

## Import Organization

- Not applicable in the conventional sense: modules do not `load` or `require` each other.
- Every top-level definition must exist before any startup invocation because AutoLISP
- The loader preflights all module paths before loading any file; a missing module loads
- No path aliases or package namespaces. All symbols share one global namespace, so the
- `(vl-load-com)` appears at `src/hoang_566.lsp:27` and again at `src/utils/entities.lsp:1`;

## Error Handling

- Wrap native/COM calls in `vl-catch-all-apply` and test `vl-catch-all-error-p`:
- Every action orchestrator installs a local `*error*` handler, saving the previous one in
- Catastrophic read failures call `h566-stop` (`src/utils/entities.lsp:21`), which prints
- Read-only pipelines return `("ok" ...)` / `("err" ...)` tuples instead of throwing;
- Recoverable user-input refusals print a Vietnamese `princ` line beginning with `\n`
- `alert` is reserved for blocking/modal conditions (13 uses), e.g. refusing a BLOCK sample
- Validation helpers centralize trust-boundary checks: `h566-loader-text-p`,
- Loader errors: `vl-catch-all-apply 'load` stops later modules, leaves

## Logging

- Prefix messages with `\n` and a stable component tag:
- Timing diagnostics use `h566-perf` (`src/functions/lowline-run.lsp:234`), which prints
- `*cp-quiet*` suppresses non-essential CPDG/DAP progress messages during DAP runs
- `alert` is used when the user must acknowledge (not for logging).
- Messages are Vietnamese; a few are ASCII-only Vietnamese

## Comments

- Nearly every non-trivial `defun` is preceded by a `;;` block that names the function,
- Comments document invariants, refusal rules, and data-shape positions, especially
- Inline `;;` comments mark subtle branch conditions (64 inline comments).
- Module headers use a `;; ----` banner for most feature modules
- Deliberate simplifications are marked `;; ponytail:` with the ceiling and upgrade path
- Only `;;` is used; there are zero single-`;` and zero triple-`;;;` comments in `src/`.

## Function Design

- Most helpers are 5-40 lines with one purpose.
- A few stateful orchestrators are very large and intentionally not split:
- Positional only; optional working variables are declared after `/`. There are no
- Functions that need many outputs mutate globals or return a tuple/list instead of
- Predicates return `T` or `nil` (`h566-live-p`, `cp-lay-visible-p`, `tb-blocked-p`).
- Success/failure commands return counts or `T`/`nil`; refusal returns `nil`.
- Multi-value helpers return tuples like `(list owned sent)` or `(list "ok" data)`.
- `nil` is meaningful and is documented ("nil means the column cannot be proven from
- No `let`, `let*`, `when`, `unless`, `setf`, or `incf` anywhere (verified 0 occurrences).
- Functional helpers are used sparingly: `mapcar` (49), `vl-sort` (34, always with
- Recursion is avoided; graph walks use explicit stacks/queues and `while`

## Module Design

- All top-level `defun`s are global; there is no privacy mechanism. Treat the prefix as
- None. The entry manifest is the only aggregation point. `screens/main.lsp` is the
- Modules perform load-time work in a fixed order: `(vl-load-com)` in the entry and in
- Public surface discipline: only `defun c:H566`. GUI callbacks route through
- Session state lives in global `*...*` variables. GUI settings persist through the
- `start_dialog` return codes are a protocol: `0` close, `4` page change, `5` request.
- Each page has a fill/actions pair (`gui-fill`/`gui-actions`, `lt-gui-fill`/`lt-gui-actions`,

## Data and Geometry Conventions

- Read entity fields through `h566-read` with an explicit code list rather than raw
- Build new entities with `tb-line-data` / `tb-poly-data`
- Tolerance constants are inline literals, not named constants. Dominant values:
- Provenance is carried in XDATA key `H566REG` and is never inferred from layer or color
- Source preservation is a project rule: create copies, delete only entities proven owned

## Observed Inconsistencies

- Parenthesis and `cond` layout is split roughly two ways across the codebase; there is no
- Global naming case is mixed (`*GUI-LAY*` vs `*cp-quiet*`).
- Module headers exist for many but not all modules, and several still name commands that
- `README.md:91` documents 525 `defun`; this checkout contains 546.
- User-facing messages mix full Vietnamese diacritics with ASCII-only Vietnamese.

<!-- GSD:conventions-end -->

<!-- GSD:architecture-start source:ARCHITECTURE.md -->

## Architecture

## System Overview

```text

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

- **One public command.** The loaded source defines exactly one `defun c:`: `c:H566` at `src/screens/main.lsp:136`. Every other entry point is a plain function (`h566-op-*`) invoked from the dialog loop or preserved as a non-GUI body.
- **No build, no modules, no dependency injection.** `load` concatenates definitions into one global namespace. Prefixes (`tb-`, `kb-`, `bc-`, `kg-`, `cp-`, `cp-reg-`, `cp-dap-`, `ltq-`, `cpg-`, `gui-`, `lt-gui-`, `h566-`) are the only module boundary.
- **Runtime symbol resolution.** AutoLISP resolves calls when executed, so a function defined in an earlier module can call a later module at runtime. Load order is only load-bearing for the 14 top-level startup forms, which must find every symbol they call already defined.
- **Dialog-driven UI.** DCL callbacks never run an operation directly. They post a request into `*GUI-REQ*` and close the dialog with `(done_dialog 5)`; the `c:H566` while-loop reopens the page and routes the request. This keeps the window complete before any prompt or drawing edit starts.
- **Native-first drawing edits.** Geometry is produced by `_.-BOUNDARY` (`src/functions/geometry-boundary.lsp:347`), `entmake` (`src/functions/dap-trace.lsp:233`, `src/actions/dongtk.lsp:85`, etc.), or native `EXTEND`-style command flows. Every output is read back and validated before being reported as made.
- **Owned, reversible mutations.** Each operation opens its own UNDO group and closes only that group (`cp-undo-ready` / `cp-undo-close` in `src/actions/boundary.lsp:4-24`). Only entities proven to belong to the current run's tail are retagged or deleted (`h566-tail` in `src/utils/entities.lsp:120`).
- **Data-only persistence.** `H566_GUI_SETTINGS_V1` is written with `vl-prin1-to-string` and read with `read` only after `gui-snap-ok` shape validation (`src/screens/snapshot.lsp:38-192`). It is never evaluated.

## Layers

- Purpose: Establish install root, validate all module paths, load modules, expose `*H566-LOAD-OK*`.
- Location: `src/hoang_566.lsp`
- Contains: Path normalization, manifest validation, registry history discovery, sequential `load` with `vl-catch-all-apply`.
- Depends on: AutoCAD `findfile`, `load`, `vl-registry-read`, `vlax-product-key`, `CPROFILE`.
- Used by: APPLOAD only.
- Purpose: Read only the requested entity fields, provide geometry primitives and output color/layer rules.
- Location: `src/utils/entities.lsp`
- Contains: `h566-object`, `h566-read`, `h566-polyverts`, `h566-tail`, `h566-retag`, `cp-source-visible-p`, vector math (`tb-v-`, `tb-dot`, `tb-cross`, `tb-len`), `cp-mat-aci`.
- Depends on: ActiveX via `vl-load-com`; later modules are called at runtime (e.g. `cp-reg-com-val`), never at load time.
- Used by: every other layer.
- Purpose: Hold and validate the UI input model: label→layer-string alist, label→sample-ENAME alist, radius, calibration scalars, captured window/selection.
- Location: `src/inputs/keys.lsp`, `src/inputs/layers.lsp`, `src/inputs/region.lsp`
- Contains: Key registries, field pick transactions, add/remove/clear with rollback, `gui-capture`, `cp-window-ssget`.
- Depends on: utility layer, snapshot save, domain readers (`cpg-pick`, `tb-segs`, `kg-*`).
- Used by: screens and operations.
- Purpose: Own dialogs, page dispatch, request routing, settings persistence, legacy migration.
- Location: `src/screens/*.lsp`
- Contains: `c:H566`, `gui-show`, `gui-request`, `gui-page`, page fill/action tables, `gui-snap-save/load/ok/once`, conflict dialog.
- Depends on: inputs, actions, snapshot; all domain helpers indirectly.
- Used by: the AutoCAD command line (`H566`).
- Purpose: Implement one user operation each, with prompts, scope capture, error handler, undo group, result reporting.
- Location: `src/actions/*.lsp`, plus `h566-op-cpdgx` in `src/functions/csv-export.lsp`
- Contains: `h566-op-giuak98`, `h566-op-bienk98`, `h566-op-morongbienk98`, `h566-op-danhcap`, `h566-op-bocat`, `h566-op-dongtk`, `h566-op-cpdg`, `h566-op-bok98`, `h566-op-bolopdap`, `h566-op-cpdgx`.
- Depends on: all function layers.
- Used by: `gui-op` (`src/screens/pld.lsp:31`), `station-gui-actions` (`src/screens/station.lsp:60`), or directly by a LISP caller for the preserved non-GUI bodies.
- Purpose: Pure or native-read/write pipelines that compute records, jobs, geometry, quantities, and exports.
- Location: `src/functions/*.lsp`
- Contains: Trim/weld chain walking, K98 classification/side extension, bocat box packing, station resolution, registration/XData, DAP graph/walk/audit, quantity CSV report, CSV export.
- Depends on: utility layer and each other through runtime calls.
- Used by: action layer and screens.

## Data Flow

### Primary Request Path (drawing operation)

### Startup / Load Path

### Input Binding Path

### Settings Persistence Path

### Quantity Reporting Path

### DAP Live Path

## Key Abstractions

- Purpose: One user action with a uniform lifecycle.
- Examples: `src/actions/dongtk.lsp:7`, `src/actions/bocat.lsp:3`, `src/actions/danhcap.lsp:3`, `src/actions/boundary.lsp:31`.
- Pattern: capture locals → install `*error*` → save OSMODE/CMDECHO/CLAYER → read inputs from `*GUI-*` when `*GUI-FROM*` is set, otherwise prompt → validate → open own UNDO group → mutate → read back → close group → restore vars → print result. `h566-op-cpdgx` and `h566-op-bocat` preserve standalone bodies without a GUI caller.
- Purpose: Decouple DCL callbacks from operation execution.
- Shape: `(page field action)` stored in `*GUI-REQ*`; `action` is one of `pick`, `field-clear`, `layers`, `clear`, `op`, `run`, `quad`.
- Locations: `src/screens/main.lsp:65`, dispatch at `src/screens/main.lsp:167-187`.
- Purpose: One canonical in-memory selection per label.
- Shape: alist of `(display-label . "layer1,layer2")`; labels include `"Lý trình"`, `"Dóng TK"`, `"Text TK"`, `"Nối nét thấp"`, `"K98"`, `"Taluy"`, `"Đáy đắp"`, `"Bo K95"`.
- Helpers: `gui-lay-get`, `gui-lay-put`, `gui-lay-add`, `tb-lay-list`, `cp-gui-join`.
- Purpose: Keep the picked entity (not just its layer) so X calibration can be measured.
- Shape: alist of `(label . ENAME)`; validated live by `gui-src` (`src/screens/main.lsp:130-134`).
- Purpose: Durable ownership/provenance for generated markers and guides.
- Shape: `(1000 "V2") (1000 role) (1000 stag) (1000 sguide) (1000 olay) (1000 tlay) (1000 ident) (1010 top) (1010 bot) (1040 axis)`.
- Locations: `cp-reg-xdata` at `src/functions/registration-record.lsp:26-38`; readers `cp-reg-marks` (`registration-box.lsp:23`), `cp-reg-recs` (`station-resolve.lsp`), `cp-reg-com-data` (`registration-record.lsp:76`).
- Purpose: Convert entity boxes into spatial cells and unions for source gathering, coverage, and seed/ownership tests.
- Examples: `bc-ent-box`, `bc-gather`, `bc-cells`, `bc-union`, `bc-cover`, `bc-map` in `src/functions/bocat-pack.lsp` and `bocat-records.lsp`.
- Purpose: Segment/chain/inside/hit/pocket math shared by CPDG, K98 and DAP.
- Examples: `cp-inside`, `cp-curve-segs`, `cp-bo-set`, `cp-pocket` in `src/functions/geometry-core.lsp` / `geometry-boundary.lsp`; `kg-chain`, `kg-keep` in `kg-chain.lsp`; `tb-segs`, `tb-chain-of` in `trim-select.lsp`.
- Purpose: Precomputed output work for the boundary orchestrator.
- Examples: `cp-k98-jobs` (`src/functions/k98-layers.lsp:178`), `cp-k98-bot-jobs` (`:360`), `cp-dap-trace-jobs` (`src/functions/dap-trace.lsp:163`).
- Pattern: Each job encodes result layer/kind, seed or path, source records, and station ownership; `cp-bo-run` consumes them uniformly and chooses DAP vs `-BOUNDARY` execution.
- Purpose: Make one run atomic and avoid touching another command's group.
- Functions: `cp-undo-ready` and `cp-undo-close` (`src/actions/boundary.lsp:4-24`), reused by `dongtk`, `bienk98`, `danhcap`, `bocat`.
- Rule: Only a group this run opened is closed; a busy host is reported, never cancelled from an error handler.

## Entry Points

- Location: `src/screens/main.lsp:136`
- Triggers: User types `H566` after APPLOAD.
- Responsibilities: Seed input state, resolve legacy conflict, run the dialog loop, save settings on close/page change, dispatch requests.
- This is the only public `c:` command in the loaded manifest (verified by scanning all modules).
- Location: `src/hoang_566.lsp:242` `(h566-loader-run)`
- Triggers: APPLOAD of `hoang_566.lsp`.
- Responsibilities: Resolve root, preflight manifest, load modules, print result.
- Locations: `src/actions/*.lsp`, `src/functions/csv-export.lsp:402`
- Triggers: `gui-op` route table (`src/screens/pld.lsp:56-65`), station page `op_dangky`, or direct call.
- GUI-invoked set: `giuak98`, `bienk98`, `morongbienk98`, `danhcap`, `cpdg`, `dongtk`, `bok98`, `bolopdap` (8 routes).
- Preserved non-GUI bodies: `h566-op-bocat` (`src/actions/bocat.lsp:3`), `h566-op-cpdgx` (`src/functions/csv-export.lsp:402`). Neither is referenced elsewhere in the loaded source.
- Locations: `trim-repair.lsp:32,169`, `lowline-run.lsp:193`, `kg-chain.lsp:164,271`, `station.lsp:56`, `geometry-core.lsp:73`, `geometry-zoom.lsp:265`, `boundary-records.lsp:377`, `csv-parse.lsp:179,274`, plus `gui-snap-once` at `csv-export.lsp:412`.
- Triggers: module load; failures print `<name> failed` to the command line.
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
- **Version control:** Git is initialized. The project still has no package/build metadata.

## Anti-Patterns

### Monolithic operation/orchestrator functions

### Load-time side effects (guarded demos)

### Cross-module global mutation without a single writer

### Duplicated undo/error boilerplate

### Documentation drift treated as source of truth

### Mixed naming ownership

## Error Handling

- `vl-catch-all-apply` around `load`, `command`, `ssget`, `entget`, `entmake`, `getvar`, file I/O, and ActiveX property access (for example `src/utils/entities.lsp:10-16`, `src/functions/geometry-boundary.lsp:347`, `src/functions/quantity-report.lsp:233-245`).
- Per-operation `*error*` rebinding: save the previous handler, restore system variables, close only the owned undo group, clear GUI scope, then restore the handler (`src/actions/boundary.lsp:48-88`).
- `h566-stop` is a hard stop for unreadable sources/geometry; it prints and calls `exit` (`src/utils/entities.lsp:21-23`). It is used where silently skipping a source would corrupt results.
- Output verification before success: `h566-tail` limits ownership to the post-run main-entity tail (`src/utils/entities.lsp:120-131`); `cp-bo-try` returns a negative count for canceled partial output; `cp-dap-trace-make`/`cp-dap-accept` delete and report rejected owned entities.
- Refusal-only defaults: missing layers, hidden sources, locked/frozen destinations, empty crossings, ambiguous station ownership, zero-area or self-intersecting rings all stop with a printed reason instead of guessing.
- CSV safety: layer names and text fields are checked for separators, quotes, newlines, and leading formula characters (`cpg-safe-lay` at `src/functions/csv-export.lsp:381-398`, `ltq-txt` at `src/functions/quantity-parse.lsp`).

## Cross-Cutting Concerns

<!-- GSD:architecture-end -->

<!-- GSD:skills-start source:skills/ -->

## Project Skills

No project skills found. Add skills to any of: `.claude/skills/`, `.agents/skills/`, `.cursor/skills/`, `.github/skills/`, or `.codex/skills/` with a `SKILL.md` index file.
<!-- GSD:skills-end -->

<!-- GSD:workflow-start source:GSD defaults -->

## GSD Workflow Enforcement

Before using Edit, Write, or other file-changing tools, start work through a GSD command so planning artifacts and execution context stay in sync.

Use these entry points:
- `/gsd-fast` for a trivial task inline, with no subagents and no PLAN.md
- `/gsd-quick` for small fixes, doc updates, and ad-hoc tasks
- `/gsd-debug` for investigation and bug fixing
- `/gsd-execute-phase` for planned phase work

Do not make direct repo edits outside a GSD workflow unless the user explicitly asks to bypass it.
<!-- GSD:workflow-end -->

<!-- GSD:profile-start -->

## Developer Profile

> Profile not yet configured. Run `/gsd-profile-user` to generate your developer profile.
> This section is managed by `generate-claude-profile` -- do not edit manually.
<!-- GSD:profile-end -->
