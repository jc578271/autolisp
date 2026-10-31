# External Integrations

**Analysis Date:** 2026-10-31

## APIs & External Services

**Network APIs:**
- None. No HTTP client, no `vlax-create-object`/`vlax-get-or-create-object` of any external COM server, no `startapp`, and no shell execution anywhere in `src/`. A full-repo search for `MSXML`, `WinHttp`, `ADODB`, `Excel`, `WScript.Shell`, `Shell.Application`, `Scripting.FileSystemObject` found only comments, never calls.
- `README.md:342` explicitly states the change has not been run in AutoCAD, DWG, GUI, MCP, COM or Excel; `src/functions/quantity-report.lsp:4` states "No Excel or CAD write".

**Host CAD API (AutoCAD):**
- AutoLISP native API — the primary integration surface. Entity read/write via `entget`, `entmake`, `entmod`, `entdel`, selection via `ssget`, tables via `tblsearch`.
- ActiveX/COM against the running AutoCAD application only:
  - `(vlax-ename->vla-object en)` and `vla-get-*`/`vla-put-*` for entity fields (`src/utils/entities.lsp:7-186`).
  - `(vla-get-ActiveDocument (vlax-get-acad-object))` plus `vla-StartUndoMark`/`vla-EndUndoMark` for UNDO grouping (`src/functions/geometry-zoom.lsp:26-33`).
  - `(vla-GetXData obj "H566REG" ...)` to read persisted entity metadata (`src/functions/registration-record.lsp:77-85`).
- AutoCAD command-line commands issued by the library: `_.UNDO` `_Begin`/`_End`, `_.U`, `_.ZOOM` `_W`/`_P`, `_.-LAYER` `_OFF`/`_ON`, `_.LAYERP`, `_.-BOUNDARY` (`src/actions/bocat.lsp`, `src/actions/danhcap.lsp`, `src/actions/giuak98.lsp`, `src/actions/dongtk.lsp`, `src/functions/geometry-zoom.lsp`, `src/functions/bocat-records.lsp:190-206`).
- `command-s` is used only if the host exposes it (guarded by `atoms-family` checks), otherwise `command` is used.

**Dialog Resource (local application integration):**
- AutoCAD DCL file `src/hoang_566.dcl` loaded by `load_dialog`/`new_dialog`/`start_dialog`/`unload_dialog` (`src/screens/main.lsp:86-128`, `src/screens/layers.lsp:6-49`, `src/screens/conflict.lsp:93-106`).
- Resolution order in `gui-path`: literal `C:/h566/hoang_566.dcl` → directory of `hoang_566.lsp` found on the search path → `hoang_566.dcl` on the search path → APPLOAD history directory of the product/profile (`src/screens/main.lsp:12-59`).

## Data Storage

**Databases:**
- None.

**Drawing-resident storage:**
- XDATA under registered application ID `H566REG`, created by `regapp` (`src/functions/registration-record.lsp:3-27`); one `(-3 ("H566REG" ...))` payload per owned output entity. Read back through both the DXF `-3` group and `vla-GetXData`.
- Layer-role conventions encode ownership (output layers listed in `src/utils/entities.lsp:134-139` and `src/functions/dap-trace.lsp:168-170`).

**File Storage:**
- CSV export chosen through `getfiled` and written with `open "w"` / `write-line` / `close`:
  - Station quantity export: `src/functions/csv-export.lsp:337-361` (`cpg-export`, `h566-op-cpdgx`).
  - X/elevation survey export: `src/functions/quantity-report.lsp:220-245` (`ltq-report`).
- CSV dialect: first line `sep=<separator>` for Excel; separator and decimal mark read from the Windows locale registry (`HKEY_CURRENT_USER\Control Panel\International` values `sList`, `sDecimal`), falling back to `,` and `.` (`src/functions/csv-export.lsp:319-322`, `src/functions/quantity-report.lsp:22-25`). Layer names are rejected if they would break the header (separator, quote, newline, leading `=`, `+`, `-`, `@`) in `cpg-safe-lay` (`src/functions/csv-export.lsp:381-398`).
- Diagnostics: a failure-only UTF-8/ASCII text capture of the DAP native boundary set is written to `TEMP`, else `TMP`, else `DWGPREFIX`, else `.`, using `(vl-filename-mktemp "h566-dap-bset-" d ".txt")` (`src/functions/dap-audit.lsp:197-260`).
- No CSV import exists. `src/functions/csv-parse.lsp` parses station-number strings from drawing text; it never opens a file.

**Caching:**
- None persistent. Session caching is via AutoLISP globals (`*GUI-LAY*`, `*GUI-ROWS*`, `*LT-*`, `*CPDG-*`, `*LTQ-*` in `src/screens/snapshot.lsp` and `src/functions/quantity-report.lsp:14`).

**Session/environment store:**
- `H566_GUI_SETTINGS_V1` written with `setenv` and read with `getenv` (`src/screens/snapshot.lsp:70`, `:139`). Content is a data-only AutoLISP list validated key-by-key before use (`gui-snap-ok`, `src/screens/snapshot.lsp:83-133`; `read` is used on the text, and the result is shape-checked — no evaluation of arbitrary code).

**Windows Registry (read-only observed):**
- APPLOAD history: `HKEY_CURRENT_USER\<vlax-product-key>\Profiles\<CPROFILE>\Dialogs\Appload\History`, values `File0..FileN` (`src/hoang_566.lsp:98-116`, `src/screens/main.lsp:27-52`).
- Locale: `HKEY_CURRENT_USER\Control Panel\International` values `sDecimal`, `sList`.
- No registry write was found.

## Authentication & Identity

**Auth Provider:**
- None. No credentials, tokens, accounts, or network identity anywhere in the source.

**Host authorization:**
- AutoCAD `SECURELOAD`/`TRUSTEDPATHS` govern module loading. The code explicitly does not modify them (`src/hoang_566.lsp:12-24`, `README.md:195-201`).

## Monitoring & Observability

**Error Tracking:**
- None (no Sentry, no remote logging).

**Logs:**
- Console output only: `princ`-based Vietnamese status messages, `h566-stop` safety stop (`src/utils/entities.lsp:21-23`), `cp-stage` progress labels (`src/functions/geometry-zoom.lsp:217-220`).
- Performance traces printed as `[H566 time] <label>: <seconds>` using `MILLISECS` in `h566-perf` (`src/functions/lowline-run.lsp:234-246`).
- DAP diagnostic text file described under File Storage (`src/functions/dap-audit.lsp:191-260`).

## CI/CD & Deployment

**Hosting:**
- AutoCAD desktop workstation; no server component.

**CI Pipeline:**
- None present. `README.md:203-320` describes offline Python regression commands under `scripts/`, but that directory and those scripts are absent from this checkout. No GitHub Actions, no build pipeline, no artifact publishing.
- The project is not a Git repository in this environment, so the commit hashes cited in `README.md` are historical notes only.

**Deployment:**
- Manual: copy the entry file, `src/hoang_566.dcl`, and the five module folders to an install root (default `C:/h566/`), then `APPLOAD` the entry in a fresh AutoCAD session (`README.md:147-170`).

## Environment Configuration

**Required env vars:**
- `H566_GUI_SETTINGS_V1` — optional; written by the tool, read at load. Invalid or absent content leaves defaults.
- `TEMP` / `TMP` — used to place DAP diagnostic files; `DWGPREFIX` is a fallback path source.
- `CPROFILE` — AutoCAD system variable (not a secret) used to build the APPLOAD registry path.

**Secrets location:**
- None. No `.env`, credential, certificate, or key file exists in this repository. `.planning/config.json` contains only GSD workflow settings.

## Webhooks & Callbacks

**Incoming:**
- None.

**Outgoing:**
- None.

## Local Application Integrations

**Spreadsheet boundary (file-based, not COM):**
- CSV files are the only interchange with Excel/other tools. The `sep=` first line and locale-derived separators are designed for Excel import. There is no Excel COM automation, XLSX writer, or template opening.

**Standalone third-party script:**
- `others/cdx.lsp` — legacy AutoLISP from cadviet.com (see header comments) defining `c:Cdx`, prompting for a point, drawing a table with `command "text"`/`"pline"`, and writing a CSV via `getfiled` + `open`/`write-line`. It is outside `*H566-MODULES*` and is never loaded or referenced by the application; loading it would add a second public command contrary to the single-`c:H566` contract documented in `README.md:8-25`.

**Explicitly absent integrations (observed):**
- No Excel/Word/Outlook COM servers.
- No database drivers (ODBC/ADODB).
- No HTTP/HTTPS, REST, SOAP, MCP, or cloud SDK calls.
- No shell/process launch (`startapp` absent).
- No printer/plot integration beyond native AutoCAD commands.

---

*Integration audit: 2026-10-31*
