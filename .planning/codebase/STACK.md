# Technology Stack

**Analysis Date:** 2026-10-31

## Languages

**Primary:**
- AutoLISP (AutoCAD Visual LISP) — 47 `.lsp` files under `src/`, about 12,913 lines including the DCL file. The entry point `src/hoang_566.lsp` (242 lines) loads 46 ordered modules declared in `*H566-MODULES*`.
- DCL (AutoCAD Dialog Control Language) — `src/hoang_566.dcl` (417 lines), defining five dialogs: `station_gui`, `kcs_gui`, `lt_gui`, `layers_gui`, `common_conflict`.

**Secondary:**
- Python 3 — referenced only for offline regression checkers in `README.md`; no `.py` files exist in this checkout (see "Tooling Not Present").
- AutoLISP (legacy, third-party) — `others/cdx.lsp` (149 lines), a standalone script credited to cadviet.com. It is not in `*H566-MODULES*`, is not referenced anywhere else, and defines its own `c:Cdx` command if loaded.

**Source encoding:**
- All `src/` files are UTF-8 with BOM and CRLF line endings (verified on `src/hoang_566.lsp`, `src/hoang_566.dcl`, `src/utils/entities.lsp`).
- `others/cdx.lsp` is ASCII with CRLF.
- `README.md` documents BOM/CRLF as a requirement for Vietnamese text to display correctly in AutoCAD: "mỗi LSP có đúng một BOM, newline CRLF".

## Runtime

**Environment:**
- Autodesk AutoCAD desktop (full AutoLISP/Visual LISP runtime) on Windows. No version is pinned in code or docs; version is **unknown/not detected**.
- Features used that constrain the host:
  - ActiveX/COM via `(vl-load-com)` and `vlax-`/`vla-` functions.
  - DCL dialog runtime (`load_dialog`, `new_dialog`, `start_dialog`, `action_tile`, etc.).
  - `command-s` only when present — guarded with `(member "COMMAND-S" (atoms-family 1))` in `src/functions/geometry-zoom.lsp:37`, `src/actions/bienk98.lsp:308`, `src/actions/dongtk.lsp:61`, `src/actions/giuak98.lsp:200`, `src/functions/geometry-boundary.lsp:336`.
  - System variables read at runtime: `CPROFILE`, `MILLISECS`, `INSUNITS`, `CMDACTIVE`, `UNDOCTL`, `OSMODE`, `CMDECHO`, `CLAYER`, `LAYERPMODE`, `EXTMIN`, `EXTMAX`, `VIEWCTR`, `VIEWSIZE`, `SCREENSIZE`, `VIEWMODE`, `TILEMODE`, `CVPORT`, `VIEWDIR`, `VIEWTWIST`, `UCSORG`, `UCSXDIR`, `UCSYDIR`, `HPGAPTOL`, `TEXTSIZE`, `DWGPREFIX`, `ERRNO`, `CECOLOR`.
  - Windows-specific registry access (`HKEY_CURRENT_USER`) and Windows path conventions (`C:/h566/`, backslash handling in `src/hoang_566.lsp:32-38`).

**Package Manager:**
- Not applicable. No `package.json`, `pyproject.toml`, `uv.lock`, `requirements.txt`, or any manifest exists in this repository.
- No lockfile.

## Frameworks

**Core:**
- AutoLISP + DCL — application structure is a single `c:H566` command (`src/screens/main.lsp:136`) driving three tabbed DCL dialog pages.
- AutoCAD ActiveX object model — object reading and edits through `vlax-ename->vla-object`, `vla-get-*`, `vla-put-*`; `vla-StartUndoMark`/`vla-EndUndoMark` on the active document in `src/functions/geometry-zoom.lsp:26-33`.
- Native entity API — `entmake`, `entget`, `entmod`, `entdel`, `entlast`, `entnext`, `ssget`, `ssname`, `ssmemb`, `tblsearch`, `regapp`.

**Testing:**
- No test framework or test files are present in this checkout.
- `README.md` documents five offline regression scripts (`scripts/check_cpdg_boundary.py`, `scripts/check_kl_export.py`, `scripts/check_low_line.py`, `scripts/check_h566_activex.py`, `scripts/check_h566_registration_perf.py`) run through `uv`. The `scripts/` directory does not exist here.
- `.planning/config.json` sets `"test_command": "PYTHONUTF8=1 uv run python -m pytest -q --tb=short"`; this is GSD tooling configuration, not an application test harness, and no pytest suite exists in the tree.

**Build/Dev:**
- No build step. Deployment is copying the tree into an install folder (documented default `C:/h566/`) and loading `src/hoang_566.lsp` with AutoCAD's `APPLOAD`.
- Loader resolves its root from `*H566-LOAD-ROOT*`, then support search path and APPLOAD history, then `C:/h566/` (`src/hoang_566.lsp:118-143`).

## Key Dependencies

**Critical (host-provided, not third-party packages):**
- AutoCAD AutoLISP interpreter and DCL runtime — required to load or run anything.
- ActiveX/COM support (`vl-load-com`) — required by `src/utils/entities.lsp:1`, `src/functions/geometry-zoom.lsp`, `src/functions/registration-record.lsp:77`, and others.
- `src/hoang_566.dcl` must sit beside the entry file; `gui-path` searches `C:/h566/hoang_566.dcl`, then the entry's directory, then APPLOAD history (`src/screens/main.lsp:12-59`).

**Infrastructure (Windows/AutoCAD facilities used):**
- Windows registry read-only: APPLOAD history under `HKEY_CURRENT_USER\<vlax-product-key>\Profiles\<CPROFILE>\Dialogs\Appload\History` (`src/hoang_566.lsp:98-116`, `src/screens/main.lsp:27-52`); locale separators from `HKEY_CURRENT_USER\Control Panel\International` (`src/functions/csv-export.lsp:319-320`, `src/functions/quantity-report.lsp:22-23`).
- Environment store `H566_GUI_SETTINGS_V1` via `setenv`/`getenv` (`src/screens/snapshot.lsp:70`, `:139`).
- File dialogs and text-file I/O: `getfiled`, `open`, `write-line`, `close` (`src/functions/csv-export.lsp:337-361`, `src/functions/quantity-report.lsp:220-245`); temp path resolution `TEMP` → `TMP` → `DWGPREFIX` with `vl-filename-mktemp` (`src/functions/dap-audit.lsp:197-204`).
- AutoCAD commands invoked from LISP: `_.UNDO`/`_.U`, `_.ZOOM`, `_.LAYER`/`_.-LAYER`, `_.LAYERP`, `_.-BOUNDARY` (`src/actions/bocat.lsp`, `src/actions/danhcap.lsp`, `src/functions/geometry-zoom.lsp`, `src/functions/bocat-records.lsp`).

**Internal data conventions:**
- XDATA application ID `H566REG` created with `regapp` and stored on output entities (`src/functions/registration-record.lsp:3-27`).
- Output layer names: `H566_BO`, `H566_VONGTRON`, `H566_LYTRINH`, `H566_DONGTK`, `H566_DONG`, `H566_DIEMBO`, `H566_BIENK98`, `566_CPDG_LDXKC`, `566_CPDG_TC`, `566_CPDG_OFF`, `566_K98_LDXKC`, `566_K98_TC`, `566_LOPDAP` (see `src/utils/entities.lsp:134-139`, `src/functions/dap-trace.lsp:168-170`).
- GUI snapshot schema version `h566-ver` 1 inside `H566_GUI_SETTINGS_V1`.

## Configuration

**Environment:**
- `*H566-LOAD-ROOT*` — optional AutoLISP global set by the user before APPLOAD; overrides module-root discovery. Not persisted by the loader.
- `*H566-MODULES*` — ordered manifest of 46 module paths, defined in `src/hoang_566.lsp:194-240`.
- `H566_GUI_SETTINGS_V1` — data-only AutoLISP list stored via `setenv`; written on dialog close/page change/accepted registration (`src/screens/snapshot.lsp:38-79`), read once per session by `gui-snap-once` (`:196-203`). Cross-session persistence is host behavior and is **not verified** in this checkout.
- No `.env` file, no secrets, and no application config files exist. `.planning/config.json` is the GSD workflow config for the agent tooling, not runtime configuration.

**Build:**
- No build configuration. Installation layout is documented in `README.md:147-170`: entry file, DCL, and the module subdirectories `utils/`, `inputs/`, `screens/`, `actions/`, `functions/` copied together under one root.

## Platform Requirements

**Development:**
- Windows (registry keys, drive-letter paths, case-insensitive path de-duplication in `src/hoang_566.lsp:40-42`).
- AutoCAD with DCL and ActiveX available.
- If offline checker scripts are needed, Python 3 plus `uv` (documented in `README.md`); not shipped here.

**Production:**
- Same AutoCAD desktop host. The code never opens, creates, or saves a drawing on disk (`src/screens/main.lsp:6-7`); it operates on the already-open drawing and exports CSV/TXT files only when the user chooses a path.
- `SECURELOAD`/`TRUSTEDPATHS` are not modified by the code; trust prompts for modules outside trusted paths are a manual host policy decision (`README.md:195-201`, `src/hoang_566.lsp:12-24`).

## Tooling Not Present

Documented but absent from this checkout (do not assume they run):
- `scripts/` directory and all `check_*.py` regression scripts referenced by `README.md`.
- Any pytest suite implied by `.planning/config.json`.
- Git metadata (the environment reports this is not a Git repository), so commit hashes cited in `README.md` cannot be resolved here.

---

*Stack analysis: 2026-10-31*
