# Codebase Concerns

**Analysis Date:** 2026-10-31

## Audit Scope

Read-only inspection of the 47 LSP files under `src/` plus the legacy script in `others/`, the DCL in `src/hoang_566.dcl`, `README.md`, `docs/autolisp.md`, and `.planning/config.json`. All 48 LSP files are parenthesis-balanced, and every `action_tile`/`set_tile` key in Lisp exists in the DCL (44 keys across 5 dialogs). No secrets or credential files are present. Findings below are separated into statically proven defects and untested/inferred risks. No AutoCAD, DWG, COM, or DCL execution was performed, so anything requiring the native host is marked as untested.

## Tech Debt

**Central command lifecycle is a 513-line function:**
- Issue: `cp-bo-run` spans `src/actions/boundary.lsp:31` through `:543` (513 lines, matching the README's own count) with roughly 60 lexically scoped variables, a nested `*error*` handler, a three-mode branch (CPDG/K98/DAP), undo-group ownership, view snapshot/restore, and two output loops.
- Files: `src/actions/boundary.lsp`
- Impact: Any change to undo, cleanup, acceptance, or timing can silently affect all three material commands (`h566-op-cpdg`, `h566-op-bok98`, `h566-op-bolopdap`). The function is the main integration point and has no automated coverage.
- Fix approach: Extract per-mode loops (`CPDG`, `K98`, `DAP`) and the undo/view lifecycle into separate functions with explicit inputs; keep `cp-bo-run` as validation plus dispatch. The dead DAP block described under Known Bugs should be removed or moved during the same change.

**`kb-extend-run` is a second monolithic state machine:**
- Issue: 399 lines (`src/actions/bienk98.lsp:33` through `:431`) with a nested `*error*` handler (`:44`), `TRIMEXTENDMODE` save/restore, undo group, output layers, and two side modes.
- Files: `src/actions/bienk98.lsp`
- Impact: Both `h566-op-bienk98` and `h566-op-morongbienk98` route through it; a regression in one mode can alter the other. Its actual size (442 lines) also breaks the repository's documented size policy (see below).
- Fix approach: Split bottom extension and side extension into named workers sharing an explicit undo/output helper.

**Verification harness referenced by documentation is absent:**
- Issue: `README.md:203-246` instructs running five Python gates (`scripts/check_cpdg_boundary.py`, `scripts/check_kl_export.py`, `scripts/check_low_line.py`, `scripts/check_h566_activex.py`, `scripts/check_h566_registration_perf.py`). No `scripts/` directory, no `*.py`, and no `pyproject.toml`/`pytest.ini` exist in the repository. `.planning/config.json` nevertheless configures `"test_command": "PYTHONUTF8=1 uv run python -m pytest -q --tb=short"`.
- Files: `README.md`, `.planning/config.json`
- Impact: The README's "2 PASS / 3 FAIL" result table (`README.md:273-300`), digest baselines, and layout/manifest checks cannot be reproduced or run. CI or a future GSD verification step invoking the configured test command will fail with "no tests" or "file not found."
- Fix approach: Commit the checker scripts and fixtures, or mark the table as historical and point to an actual runnable command. Remove or correct the `.planning/config.json` test command until a suite exists.

**Documented commit baselines cannot be resolved:**
- Issue: `README.md:273-300` refers to code-only commit `8f25c5a` and reference `264c89360891c51dc09dbaf0b674cafd71366b9e` for parity and baseline reconstruction. The checkout has no `.git` directory and `git rev-parse` reports "not a git repository", so neither hash, nor the historical 12-module manifest used for comparison, is available.
- Files: `README.md`, repository root
- Impact: The claimed parity results, the old 812/33be oracle, and the allowlist proof cannot be audited or rerun; any future change lacks a recoverable baseline.
- Fix approach: Put the project under version control, preserve the referenced objects, or convert the baselines into checked-in fixtures with checksums.

**README metrics and policy are stale:**
- Issue: The module table (`README.md:33-80`) and summary (`README.md:91`) are out of date. Measured with `splitlines()`:
  - `src/functions/bienk98.lsp` (table says 248): 442 lines; `src/functions/k98-side.lsp` (153): 347; `src/functions/trim-repair.lsp` (407): 449; `src/functions/lowline-run.lsp` (232): 246; `src/actions/danhcap.lsp` (219): 215; `src/functions/registration-box.lsp` (377): 381.
  - README says 525 defuns; the source has 551 top-level defuns and 557 total including six nested `*error*` handlers.
  - The module count (46) and startup-form count (14) are accurate.
- Files: `README.md`, all modules under `src/`
- Impact: The stated 200-400 line policy with exactly three exceptions (`README.md:82-88`) is contradicted by `src/actions/bienk98.lsp` at 442 lines, which is not one of the three named exceptions. Reviewers and future phases will size and scope work against wrong numbers.
- Fix approach: Regenerate the table from the filesystem and either accept a fourth exception or split `bienk98.lsp`; update the defun count.

**Install layout in README does not match the repository:**
- Issue: `README.md:149-163` says to copy the contents of `autolisp/` into `C:/h566/` such that `hoang_566.lsp` and `hoang_566.dcl` sit at the destination root. In this checkout both entry files are under `src/` (`src/hoang_566.lsp`, `src/hoang_566.dcl`); there is no root-level entry. The example override path in `src/hoang_566.lsp:11` (`D:/cty566/kcs-tool/autolisp`) also differs from the actual project root (`D:/cty566/autolisp`).
- Files: `README.md`, `src/hoang_566.lsp`
- Impact: Following the documented copy step produces `C:/h566/src/hoang_566.lsp`, so the documented APPLOAD path fails. New installs will fall back to error messages or the wrong directory.
- Fix approach: Make the documented source root explicit (`src/`), or move the entry/DCL to the repository root and keep modules under `src/`.

**Duplicated APPLOAD-history and DCL discovery logic:**
- Issue: Registry history enumeration is implemented twice with different details: `src/hoang_566.lsp:98-116` (loader root) and `src/screens/main.lsp:27-52` (dialog path).
- Files: `src/hoang_566.lsp`, `src/screens/main.lsp`
- Impact: A fix to registry key construction, profile handling, or path normalization must be applied twice; drift can make the loader and GUI resolve different installations.
- Fix approach: One shared resolver returning both root and DCL directory.

**Load-time self-tests live inside production modules:**
- Issue: Eleven demo functions run as top-level forms during APPLOAD (e.g., `src/functions/trim-repair.lsp:32`, `:169`; `src/functions/csv-parse.lsp:179`, `:274`; `src/functions/geometry-core.lsp:73`; `src/functions/boundary-records.lsp:377`; `src/functions/kg-chain.lsp:164`, `:271`; `src/functions/lowline-run.lsp:193`; `src/screens/station.lsp:56`; `src/functions/geometry-zoom.lsp:265`). `gui-stat-demo` mutates the global `*GUI-LAY*` and restores it (`src/screens/station.lsp:39-56`); `src/functions/geometry-zoom.lsp:17` also resets `*cp-in-err*` and `*cp-quiet*` at load.
- Files: those listed above
- Impact: Production code carries test scaffolding in the load path. A demo that errors after mutating a global leaves the session altered; there is no test runner or isolation.
- Fix approach: Move demos to a separate test-only module excluded from `*H566-MODULES*`, or at minimum restore globals in `unwind-protect`-style cleanup.

**Dead helper and legacy symbols:**
- Issue: `cp-reg-owned` (`src/functions/registration-box.lsp:114-116`) has no callers; `cp-dap-pt` (`src/functions/dap-jobs.lsp:277`) and `cp-dap-accept` (`src/functions/boundary-records.lsp:240`) are reachable only through the unreachable DAP block described below.
- Files: `src/functions/registration-box.lsp`, `src/functions/dap-jobs.lsp`, `src/functions/boundary-records.lsp`, `src/actions/boundary.lsp`
- Impact: Readers cannot tell which of the two DAP implementations is live; fixes get applied to dead code.
- Fix approach: Delete or clearly isolate legacy helpers; keep one DAP acceptance path.

**Hard-coded output layer vocabulary spread across modules:**
- Issue: Layer names such as `566_CPDG_LDXKC`, `566_CPDG_TC`, `566_K98_LDXKC`, `566_K98_TC`, `566_LOPDAP`, `H566_VONGTRON`, `H566_BO`, `H566_LYTRINH`, `H566_DONG`, `H566_DONGTK`/`H566_dongtk`, `H566_BIENK98`/`H566_bienk98`, `H566_dayk98` are repeated literally. Occurrence counts include 12x `566_CPDG_LDXKC`, 10x `566_LOPDAP`, 9x `566_CPDG_TC`. Casing is inconsistent even though AutoCAD layer names are case-insensitive.
- Files: `src/actions/boundary.lsp`, `src/functions/dap-trace.lsp`, `src/functions/dap-jobs.lsp`, `src/functions/k98-layers.lsp`, `src/utils/entities.lsp`, `src/functions/trim-select.lsp`
- Impact: Renaming or adding a role layer requires synchronized edits; a missed literal silently changes source exclusion, color validation, or output targeting.
- Fix approach: Centralize names in one table/accessor and use `strcase` comparisons.

## Known Bugs

### Confirmed by static structure: the DAP acceptance and diagnostic block is unreachable

- Symptoms: On a live DAP (Bo K95) run, the stronger post-request validator `cp-dap-accept` never runs, and the failure-only native-boundary diagnostic file described in `src/functions/dap-audit.lsp:191-260` is never written. The message "DAP chưa xác nhận được quyền sở hữu/dọn nét mới; giữ nhóm UNDO để kiểm tra" (`src/actions/boundary.lsp:451`) can never print.
- Files: `src/actions/boundary.lsp:304-474`, `src/functions/boundary-records.lsp:240-274`, `src/functions/dap-audit.lsp:249-260`, `src/functions/dap-jobs.lsp:277`
- Trigger: Run `H566` with the DAP action (`h566-op-bolopdap`, `src/actions/boundary.lsp:548`) on a drawing with valid Bo K95 rings. The live branch at `src/actions/boundary.lsp:286-303` calls `cp-dap-trace-make`; the enclosing `(if (not (equal kind "DAP")) ...)` at `:304` means every DAP-only branch inside it (`:337`, `:345`, `:367`, `:371`, `:381`, `:393`, `:415`, `:423`, `:439`) is false/unreachable. The only call to `cp-dap-accept` is `:419`, the only call to `cp-dap-set-print` is `:426`, and the only call to the legacy `cp-dap-pt` is `:346`.
- Workaround: None available in the command. The live path still performs geometry and layer/color/space/vertex readback in `cp-dap-trace-make` (`src/functions/dap-trace.lsp:219-261`), so basic acceptance is not absent, but Taluy/day coverage validation and the documented diagnostic capture are.
- Fix approach: Move the DAP block into the live DAP branch (or into `cp-dap-trace-make`) and pass a request-time view snapshot; otherwise delete it and remove the misleading messages/docs.

### Suspected (not proven offline): exact equality rejects computed segment intersections

- Symptoms: DAP noding may refuse a proper X crossing with `*CP-DAP-WHY* = "giao-nut-khong-xac-dinh-so"`, causing the whole DAP request to stop.
- Files: `src/functions/dap-trace.lsp:36-55`
- Trigger: Two non-collinear source segments that cross strictly inside both segments (not at a shared endpoint). The code computes the intersection twice (`pa` from `a`/`r`, `pb` from `c`/`s`) and requires `(equal pa pb)` with no fuzz factor (`:52`). Different arithmetic paths generally differ in the last bits, and AutoLISP `equal` on reals defaults to exact comparison.
- Workaround: Draw crossings only at shared endpoints/T-contacts until verified in AutoCAD.
- Fix approach: Compare with a coordinate-scaled tolerance (the file already has `cp-dap-trace-on-segment`, `:28-35`) and use one canonical intersection point, or explicitly document that only shared vertices are supported.

### Suspected (not proven offline): GUI settings are not durable across AutoCAD restarts

- Symptoms: Layer selections, radius, X calibration, page, and KL lists can disappear after closing and reopening AutoCAD even though the dialog reports saves.
- Files: `src/screens/snapshot.lsp:38-79` (`gui-snap-save`), `:138-192` (`gui-snap-load`)
- Trigger: Close AutoCAD and start a new session. The snapshot is stored only with `(setenv "H566_GUI_SETTINGS_V1" ...)` (`:70-71`) and read with `(getenv ...)` (`:139`). There is no registry or file write for this value anywhere in the repository; AutoLISP environment variables set with `setenv` are process-scoped, so persistence across host restarts depends on undocumented AutoCAD behavior.
- Workaround: Re-enter settings after each AutoCAD start.
- Fix approach: Persist to the registry/file store, or explicitly document the snapshot as session-only and remove "persists" claims from comments.

### Suspected (not proven offline): an error after a partial write can leave output without rollback

- Symptoms: After a failure during a material loop, the command closes its undo group but may not send `U`, leaving partially created entities; messages may say "chưa xác nhận hoàn tác" while the group is already closed.
- Files: `src/actions/boundary.lsp:48-88`, `:253-268`, `:487-490`; `src/actions/bienk98.lsp:44-71`
- Trigger: An error raised after `-BOUNDARY`/`entmake` succeeds but before `chg` is set. In `cp-bo-run`, `chg` is not set merely because a mutation was attempted; it is set for newly created layers (`:268`), a negative/failed DAP result (`:302`, `:438`), or counted results (`:487`). The error path calls `cp-undo-close uopen chg T` (`:76`), which only sends `U` when `changed` is true. A failure inside `cp-dap-trace-make` after `entmake` can therefore leave a ring that was never accepted.
- Workaround: Inspect the drawing and use `UNDO` manually after any error message.
- Fix approach: Set an "attempted mutation" flag before calling the native/creation step and roll back on any abort; verify `UNDOCTL`/entity absence after `U` as the README already requires.

### Documented but not reproducible: three offline gates are reported failing

- Symptoms: `README.md:278-292` reports exit 1 for `check_cpdg_boundary.py` ("the run label must be a local"), `check_h566_activex.py` ("native entity reader remains"), and `check_h566_registration_perf.py` (digest `(1139, 4c01f4...)` vs old oracle `(812, 33be...)`).
- Files: `README.md`; the referenced scripts do not exist
- Trigger: Attempt to run the documented commands; they cannot be found. The ActiveX assertion is consistent with the still-present ActiveX usage (91 `vla-`/`vlax-` references across the modules), but the exact failing assertion cannot be located.
- Workaround: Treat the table as historical until the scripts are restored.
- Fix approach: Restore the harness and the old oracle, or re-baseline with a committed, runnable test.

## Security Considerations

**`h566-stop` terminates AutoCAD from routine read failures:**
- Risk: `h566-stop` (`src/utils/entities.lsp:21-23`) calls `(exit)`, which exits the host application, not merely the running command. It is invoked from 12 sites, including per-entity reads (`src/utils/entities.lsp:15`, `:59`, `:91`, `:93`, `:107`, `:128`), registration scans (`src/functions/registration-box.lsp:50`, `:249`, `:320`, `:361`), marker creation (`src/functions/registration-one.lsp:140`), and the quantity report (`src/functions/quantity-shapes.lsp:130`). An unreadable entity, XDATA failure, or unsupported polyline width can therefore close AutoCAD and risk unsaved work.
- Files: `src/utils/entities.lsp`, `src/functions/registration-box.lsp`, `src/functions/registration-one.lsp`, `src/functions/quantity-shapes.lsp`
- Current mitigation: Messages identify the refusal reason before exiting; no confirmation prompt or save check exists.
- Recommendations: Abort the command and return nil/error instead of exiting; reserve `exit` for an explicit user command. At minimum, prompt before exiting and document the behavior in the README.

**Residual CSV-export exposure, currently contained:**
- Risk: `cpg-csv-f` (`src/functions/csv-export.lsp:385-392`) quotes only fields containing the separator or a quote and does not neutralize spreadsheet formula prefixes. Layer names are separately checked by `cpg-safe-lay` (`:381-398`), and station labels are flattened to digits/`K`/`M`/`+`/`.`/`,` by `cpg-flat` (`src/functions/csv-parse.lsp:12-24`) and accepted only if they parse as a station (`:87-121`). No reachable formula-injection path was found for current columns.
- Files: `src/functions/csv-export.lsp`, `src/functions/csv-parse.lsp`, `src/functions/quantity-parse.lsp`
- Current mitigation: Layer-name separator/quote/newline/formula-prefix guard; flattened, parsed station labels; `ltq-csv` handles CR/LF for the quantity report (`src/functions/quantity-parse.lsp:34-47`).
- Recommendations: Apply the same formula-prefix neutralization to every string cell before adding any raw-text column; reuse one CSV writer for both exporters so the newline/quote rules cannot diverge.

**Loader executes modules from a discovered directory without integrity checks:**
- Risk: The loader resolves a root from `*H566-LOAD-ROOT*`, `findfile`, or APPLOAD registry history, then `load`s all 46 modules from it (`src/hoang_566.lsp:118-192`). It refuses ambiguous roots, but any tampered `hoang_566.lsp` earlier in the support search path can win. There is no signature, hash, allowlist, or path-canonicalization beyond slash normalization.
- Files: `src/hoang_566.lsp`
- Current mitigation: All module paths are checked before the first `load`; conflicting roots are refused; `SECURELOAD`/`TRUSTEDPATHS` are never modified (`README.md:195-201`).
- Recommendations: Provide a documented hash/signature check for a release bundle, and keep the installation directory under `TRUSTEDPATHS`.

**Legacy third-party script remains in the repository:**
- Risk: `others/cdx.lsp` defines `c:Cdx` (`:12`), is not part of `*H566-MODULES*`, comments out its local declarations (`(defun c:Cdx (); / ...)`), mutates globals `h`/`tx`/`ty`, opens an undo group with `(command "Undo" "BEGIN")` (`:20`) without a matching error handler, writes user-selected files, and parses drawing text with `read` (`:34`). If accidentally APPLOADed it violates the documented "only `c:H566`" contract and can alter drawings.
- Files: `others/cdx.lsp:1-13`, `:145-149`
- Current mitigation: Not referenced by the manifest or README; not loaded.
- Recommendations: Move to an explicitly labeled archive outside the shipped tree, or delete it.

**Snapshot parsing uses `read` on environment data:**
- Risk: `gui-snap-load` calls `(vl-catch-all-apply 'read (list raw))` on `H566_GUI_SETTINGS_V1` and then validates it (`src/screens/snapshot.lsp:138-146`, `:81-133`). `read` does not evaluate, and `gui-snap-ok` enforces exact keys/shapes, but parsing is still driven by user-writable environment data (memory/CPU exposure on pathological input).
- Files: `src/screens/snapshot.lsp`, `src/screens/conflict.lsp`
- Current mitigation: Strict post-parse whitelist; errors are caught; `*H566-MIG*` blocks overwrites while a legacy conflict is unresolved.
- Recommendations: Add a length cap before `read`, and print a diagnostic when a snapshot is rejected (currently rejection is silent).

## Performance Bottlenecks

**Pairwise DAP noding is O(E^2) with list rebuilds:**
- Problem: `cp-dap-trace-node` compares every edge pair and rebuilds the entire cuts list per insertion via `append` (`src/functions/dap-trace.lsp:79-107`). The comment acknowledges the ceiling and defers a spatial index.
- Files: `src/functions/dap-trace.lsp`
- Cause: No spatial index; `append`/`nth` over growing lists.
- Improvement path: Bucket edges by X/Y grid, use arrays or a pre-sized vector, and index cuts by edge number. Add a native benchmark on a dense section before and after.

**Ring self-intersection check is O(n^2) or worse:**
- Problem: `cp-dap-trace-simple-p` (`src/functions/dap-topology.lsp:62-78`) tests every non-adjacent segment pair and uses `member` over the point list for duplicates. `cp-dap-trace-normalize` repeatedly rebuilds the ring (`src/functions/dap-trace.lsp:182-202`).
- Files: `src/functions/dap-topology.lsp`, `src/functions/dap-trace.lsp`
- Cause: No sweep line or bounding-box prefilter; repeated `append`/`member`.
- Improvement path: Add a simple bounding-box rejection per pair and deduplicate vertices with a sorted list; cap ring length and report the cap.

**Low-line processing is pairwise per band:**
- Problem: `tb-low-one` compares every segment against every other segment in a band and recomputes parameters (`src/functions/lowline-run.lsp:45-89`); `tb-low-paths` repeats bands (`:36-41`). The comment explicitly defers a spatial index.
- Files: `src/functions/lowline-run.lsp`
- Cause: O(n^2) intersection/parameter passes.
- Improvement path: Bucket by overlapping XY bands, or prefilter by bounding boxes; measure on a dense section.

**Full-database scans and per-entity COM reads repeat per operation:**
- Problem: `ssget "X"` scans appear 14 times, including `src/utils/entities.lsp:13`, `:127`, `src/functions/registration-box.lsp:25`, `src/functions/csv-export.lsp:55`, `:187`, `src/functions/k98-class.lsp:123`, `:142`, `src/functions/bocat-records.lsp:136`, `src/functions/kg-chain.lsp:301`. `cp-reg-marks` then performs a COM read of every marker (`src/functions/registration-box.lsp:47-51`), and `h566-read` marshals ActiveX objects per field.
- Files: those listed above
- Cause: Native selection sets are the only reliable query; caches are command-scoped.
- Improvement path: Cache marker decodes for the duration of a GUI operation (already done for batch registration via `*REG-MARKS*`); avoid repeated scans inside loops; benchmark with the missing registration harness.

**Hard 2000-job truncation is silent until after processing:**
- Problem: `cp-bo-run` truncates `jobs` to the first 2000 before running and prints "Đã dừng ở 2000 mặt cắt" only at `src/actions/boundary.lsp:519`, after the loop. There is no cap on source edges, ring vertices, or segments per section.
- Files: `src/actions/boundary.lsp:221-234`, `:519`
- Cause: Defensive cap without a pre-run warning and without an edge/vertex budget.
- Improvement path: Report truncation before any native call, expose the limit as a setting, and add per-section complexity guards.

**Recursive character/list processing has no depth guard:**
- Problem: `cpg-ati`, `cpg-flat-l`, `cpg-oknum`, and `cpg-dq-l` recurse per character/element (`src/functions/csv-parse.lsp:1-23`, `:41-58`, `:374-382`). Very long MTEXT or quote-heavy fields could exhaust the AutoLISP stack during export or parsing.
- Files: `src/functions/csv-parse.lsp`
- Cause: Recursion instead of iterative loops/`vl-string-search`.
- Improvement path: Convert to `vl-string-search`/`while` loops and cap accepted text length.

## Fragile Areas

**Undo-group and view lifecycle:**
- Files: `src/actions/boundary.lsp:10-24`, `:48-88`, `:259-283`, `:475-520`; `src/actions/bienk98.lsp:44-71`, `:390-405`; `src/functions/geometry-zoom.lsp:19-57`
- Why fragile: Correctness depends on `UNDOCTL` bits, `CMDACTIVE` being zero, the group being opened by this run, and `U` being sent only when a change belongs to the run. `cp-cmd` (`src/functions/geometry-zoom.lsp:19-41`) uses ActiveX for `UNDO Begin/End` but the native `_.U` command for rollback, and refuses `_.U` when `*cp-in-err*` is set (`:34`). Native behavior of `StartUndoMark`/`EndUndoMark` against `UNDOCTL` is unverified offline.
- Safe modification: Do not add commands or entity edits between `UNDO Begin` and `End` outside the guarded helpers; keep `cp-undo-ready`/`cp-undo-close` as the only gate; add a native test that aborts mid-loop and checks `UNDOCTL` and entity counts.
- Test coverage: None automated.

**Global mutable state and load order:**
- Files: `src/inputs/keys.lsp`, `src/screens/snapshot.lsp`, `src/functions/geometry-zoom.lsp:17`, `src/actions/boundary.lsp:41-47`, `src/functions/lowline-run.lsp:234-246`
- Why fragile: 52 `*...*` symbols with 644 references (for example `*CP-K98-WHY*` 101 references, `*GUI-LAY*` 51, `*CPDG-RAD*` 45, `*GUI-FROM*` 43, `*CP-DAP-WHY*` 34, `*error*` 29, `*GUI-WIN*` 28). `*error*` is globally redefined by each command (`src/actions/boundary.lsp:48`, `src/actions/bienk98.lsp:44`, `src/actions/bocat.lsp:12`, `src/actions/danhcap.lsp:13`, `src/actions/dongtk.lsp:11`, `src/actions/giuak98.lsp:12`) and restored on normal/error exits. Load-time demos and `(setq *cp-in-err* nil *cp-quiet* nil)` at `src/functions/geometry-zoom.lsp:17` mutate them during APPLOAD. The 46-module manifest and 14 startup forms make call resolution load-order dependent (`README.md:127-145`).
- Safe modification: Pass values explicitly where possible; keep all `setq` of settings inside seed/load/save helpers; never add a new top-level form without placing it after its dependencies. The absent layout checker means this is manual.
- Test coverage: Only the in-module demos; no dependency or load-order test.

**ENAME caches survive drawing switches:**
- Files: `src/inputs/keys.lsp:54-63`, `src/screens/main.lsp:130-134`, `src/screens/snapshot.lsp:166-167`, `src/functions/quantity-shapes.lsp:116-124`, `src/functions/quantity-rows.lsp:93-111`, `src/functions/registration-box.lsp:212-227`
- Why fragile: `*GUI-ROWS*`, `*GUI-PICK*`, `*LT-PICK*`, `*LTQ-SPACES*`, `*LTQ-HITS*`, `*LTQ-TK-INDEX*`, `*REG-GEOM*`, and `*REG-MARKS*` hold ENAMEs, with no `vlr-` document reactor and no clear on document activation. Some caches are reset per report (`src/functions/quantity-report.lsp:14`) and per batch (`src/actions/giuak98.lsp:14`), but GUI-row ENAMEs are not cleared when the active drawing changes.
- Safe modification: Clear ENAME-bearing caches at the start of every command and on document activation; validate ENAMEs against the active database before use.
- Test coverage: None.

**Tolerance and unit assumptions:**
- Files: `src/functions/dap-trace.lsp:31-35`, `:52`, `:210-211`; `src/functions/k98-class.lsp:57-74`; `src/functions/csv-parse.lsp:313-331`; `src/functions/csv-export.lsp:281-288`
- Why fragile: Tolerances are ad hoc: 125 uses of `1e-6`, 60 of `1e-8`, 39 of `1e-9`, 18 of `1e-4`, 7 of `1e-12`, plus a coordinate-scaled bound in `cp-dap-trace-on-segment`. Some comparisons are exact (`(equal pa pb)` at `dap-trace.lsp:52`, point membership at `dap-topology.lsp:65`), while others use fixed absolute fuzz. `INSUNITS` is used only when scaling exported areas (`csv-export.lsp:281-288`, `csv-parse.lsp:362-371`); geometry logic assumes drawing units. `cpg-fixed` adds a scale-relative epsilon `(* scale 1e-6)` (`csv-parse.lsp:313-331`), which can shift rounding at large magnitudes (the comment itself cites 1e9 at 3 places).
- Safe modification: Define named tolerances per use (contact, containment, duplicate, rounding), document their unit, and test at drawing-unit extremes.
- Test coverage: Demos cover small synthetic values only.

**Hard-coded DCL path precedence can load a stale dialog:**
- Files: `src/screens/main.lsp:12-59` (`gui-path`), `src/hoang_566.lsp:118-143` (root resolution)
- Why fragile: `gui-path` returns `C:/h566/hoang_566.dcl` first (`main.lsp:13`) even when the entry was loaded from another root via `*H566-LOAD-ROOT*` or APPLOAD history. A stale DCL without newer keys (for example `f_bok95`) makes `new_dialog` or `action_tile` fail, while the Lisp side is current.
- Safe modification: Prefer the directory of the resolved entry/DCL next to the loaded LSP, and only then fall back to `C:/h566`; keep the Lisp and DCL versions in lockstep.
- Test coverage: None; DCL/Lisp key parity was verified in this audit for the checked-in pair only.

**Encoding and packaging constraints are unenforced:**
- Files: all `src/*.lsp` and `src/hoang_566.dcl`
- Why fragile: Every LSP and DCL file under `src/` currently has a UTF-8 BOM and CRLF (verified byte-wise); `others/cdx.lsp` is ASCII with LF line endings and no BOM. `README.md:169-170` requires BOM + CRLF for correct Vietnamese display. The absent checker means a single editor save (BOM stripped or LF converted) can corrupt strings with no repository-level guard. The DCL also begins with a BOM; native DCL tolerance for that BOM is unverified.
- Safe modification: Add a committed encoding check (`.gitattributes` plus the missing Python gate) before editing; keep new files byte-identical in BOM/CRLF conventions.
- Test coverage: None.

**Loader partial-load semantics:**
- Files: `src/hoang_566.lsp:145-192`
- Why fragile: All paths are checked before the first `load`, but once loading starts there is no rollback. A native load error stops later modules and leaves `*H566-LOAD-OK*` nil while earlier definitions and side effects remain. `load` returning `nil` is treated as success (`:167-174`). Re-APPLOAD redefines functions but cannot remove obsolete `c:` commands, and `*H566-GUI-LOADED*` is not reset.
- Safe modification: Load into a fresh namespace or version the module set; at minimum, print the loaded-module count and make a nil `load` result an explicit warning. Never rely on APPLOAD to undo a prior version.
- Test coverage: None; README describes the behavior but no test exists.

**Legacy conflict state blocks saving:**
- Files: `src/screens/snapshot.lsp:38-44`, `src/screens/main.lsp:140-154`, `src/screens/conflict.lsp:6-40`
- Why fragile: While `*H566-MIG*` is non-nil, `gui-snap-save` refuses to write anything, and `c:H566` returns without opening the main dialog. If the conflict DCL is missing or the user cancels, settings stay unsaved indefinitely and the only feedback is a command-line line.
- Safe modification: Offer an explicit "keep old" / "keep new" / "discard" path with a visible message; ensure the conflict dialog is resolved before blocking saves.
- Test coverage: None.

## Scaling Limits

**Section count:**
- Current capacity: 2000 jobs per run, truncated silently before processing (`src/actions/boundary.lsp:221-234`).
- Limit: The 2001st section is dropped; the warning prints only after the run (`:519`).
- Scaling path: Pre-run warning/count, configurable limit, pagination, or per-section resume.

**Source graph size:**
- Current capacity: Unbounded edge list; O(E^2) noding and O(n^2) ring checks (`src/functions/dap-trace.lsp:79-107`, `src/functions/dap-topology.lsp:62-78`).
- Limit: Dense sections or long chains will consume time quadratically and may appear hung; the walk is bounded by `(* 2 (length edges))` (`dap-topology.lsp:21`) but per-edge work grows.
- Scaling path: Spatial index, edge/vertex budgets, progress reporting, and cancellation.

**Seed coverage:**
- Current capacity: At most 16 seed points (center plus 6x6 grid restricted to 16) in `cp-seeds` (`src/functions/geometry-boundary.lsp:246-285`).
- Limit: Very concave pockets may contain no tested free seed and be refused (`cp-bo-seeds` only uses the U center, `:310-313`).
- Scaling path: Adaptive seed search with a documented cap and refusal reason; do not silently widen.

**Database and COM throughput:**
- Current capacity: Full `ssget "X"` scans plus one COM read per marker per operation; the registration harness that supposedly measures this is missing.
- Limit: Large drawings with many `H566_*` markers or text labels will slow every command; repeated scans inside loops are visible in `src/functions/k98-class.lsp:123`, `:142` and `src/functions/registration-box.lsp:25`.
- Scaling path: One cached marker index per command, spatial filtering by window/layout, and a measured native benchmark.

## Dependencies at Risk

**AutoCAD AutoLISP / ActiveX runtime:**
- Risk: The code depends on `vl-load-com`, 91 `vla-`/`vlax-` references, `command-s` (checked dynamically at `src/functions/geometry-zoom.lsp:37`, `src/actions/boundary.lsp:336`, `src/actions/giuak98.lsp:200`), DCL dialogs, `getfiled`, `vl-filename-mktemp`, and `vl-registry-read`. No minimum AutoCAD version or compatibility matrix is stated; older releases without `command-s` degrade to refusals.
- Files: `src/utils/entities.lsp:1`, `src/functions/geometry-zoom.lsp`, `src/actions/boundary.lsp`, `src/actions/giuak98.lsp`
- Impact: A host upgrade or a different AutoCAD product can break noding, boundary creation, or the dialog without a code change.
- Migration plan: Document a tested AutoCAD version range and add a startup capability report (`command-s`, COM, DCL).

**Windows-only assumptions:**
- Risk: Registry paths `HKEY_CURRENT_USER\Control Panel\International` (`src/functions/csv-export.lsp:319-320`, `src/functions/quantity-report.lsp:22-23`) and `HKEY_CURRENT_USER\<product key>\Profiles\...\Appload\History` (`src/hoang_566.lsp:103-105`, `src/screens/main.lsp:31`), plus `C:/h566` defaults and `TEMP`/`TMP` diagnostics (`src/functions/dap-audit.lsp:197-204`).
- Impact: macOS AutoCAD is effectively unsupported; even on Windows, redirected profiles or registry policy can make discovery/export locale handling fail.
- Migration plan: Guard registry access, provide a file-based settings/locale fallback, and document Windows-only support explicitly.

**DCL packaging:**
- Risk: `hoang_566.dcl` must sit next to the entry (`src/hoang_566.lsp:4`, `src/screens/main.lsp:8`). The repository has no packaging step, no version stamp shared by Lisp and DCL, and `gui-path` may pick a stale `C:/h566` copy.
- Impact: Partial upgrades produce a dialog missing new keys or actions.
- Migration plan: Ship LSP+DCL as one versioned bundle and verify a shared version key at runtime.

**Third-party `others/cdx.lsp`:**
- Risk: Unknown provenance/license, downloaded from cadviet.com (`others/cdx.lsp:1-4`), with global state, no local declarations, `read` of drawing text, and no error handling.
- Impact: Accidental load adds `c:Cdx`, mutates drawings, and can leave an open undo group.
- Migration plan: Remove from the shipped tree or quarantine with a license/notice file.

## Missing Critical Features

**No runnable automated test suite or CI.**
- Problem: The only tests are eleven startup demos embedded in production modules; the documented Python harness is absent. There is no `.github/`, no test configuration, and `.planning/config.json` points at a nonexistent pytest suite.
- Blocks: Regression protection for the 513-line lifecycle, DAP noding, registration, CSV export, and GUI routing.

**No native acceptance harness or DWG fixtures.**
- Problem: `README.md:322-342` explicitly states native AutoCAD UAT has not been performed; there are no sample DWGs, scripts, or capture files. DAP diagnostics are the only intended capture, and their writer is unreachable (see Known Bugs).
- Blocks: Any claim that the DAP ring, undo behavior, view restore, or Vietnamese rendering works in the real host.

**No command unloading or version isolation.**
- Problem: `c:H566` is the only public command in `src/` (verified), but there is no `undefun`/unload path; old `c:` commands from a previous APPLOAD remain in memory. `others/cdx.lsp` can add `c:Cdx`. `*H566-GUI-LOADED*` intentionally survives re-APPLOAD.
- Blocks: Clean upgrade and reproducible command surface in a long-lived session.

**No persistent diagnostics or log.**
- Problem: Failures are printed to the AutoCAD command line (`princ`) and lost. `cp-dap-set-print` (`src/functions/dap-audit.lsp:249`) is unreachable; `gui-snap-load` silently ignores rejected settings (`src/screens/snapshot.lsp:138-191`).
- Blocks: Post-incident analysis and support without asking the user to reproduce with Command History enabled.

**No durable settings store (see Known Bugs).**
- Problem: `H566_GUI_SETTINGS_V1` is only a process environment value.
- Blocks: Reliable configuration across AutoCAD restarts.

**No multi-document isolation.**
- Problem: ENAME-bearing globals and command-scoped caches are not tied to a document; no reactors exist.
- Blocks: Safe use when switching drawings in one session.

## Test Coverage Gaps

**Command lifecycle and undo:**
- What's not tested: `cp-bo-run` CPDG/K98/DAP paths, `cp-undo-ready`/`cp-undo-close`, error rollback, the 2000-job cap, view snapshot/restore.
- Files: `src/actions/boundary.lsp`, `src/functions/geometry-zoom.lsp`, `src/functions/geometry-boundary.lsp`
- Risk: A regression can leave partially created or orphaned entities, or send `U` into another command's group.
- Priority: High.

**DAP graph construction and validation:**
- What's not tested: noding of crossings/T-contacts/overlaps, exact-equality intersection handling, anchor selection and CW direction, Taluy fill/cut classification, generated end-to-start closure, readback acceptance, deletion on rejection.
- Files: `src/functions/dap-trace.lsp`, `src/functions/dap-topology.lsp`, `src/functions/boundary-records.lsp`, `src/functions/dap-jobs.lsp`
- Risk: Wrong or missing DAP rings on real drawings; silent refusals with a reason code.
- Priority: High.

**Registration markers:**
- What's not tested: `cp-reg-marks` V2 XDATA decoding, duplicate/remote marker ownership, `cp-reg-one` create-before-retire, batch index updates, XDATA size limits for long station text, cross-space handling.
- Files: `src/functions/registration-box.lsp`, `src/functions/registration-one.lsp`, `src/functions/registration-record.lsp`, `src/actions/giuak98.lsp`
- Risk: Markers lost, duplicated, or fatal `exit` on a COM/XData failure.
- Priority: High.

**CSV export and report:**
- What's not tested: separator/decimal locale combinations, quoting of CR/LF, overwrite behavior, partial writes, `INSUNITS` scaling, REGION skipping, duplicate X merging, formula-prefix handling for future columns.
- Files: `src/functions/csv-export.lsp`, `src/functions/csv-parse.lsp`, `src/functions/quantity-report.lsp`, `src/functions/quantity-rows.lsp`
- Risk: Malformed or misleading quantities delivered to Excel with no error.
- Priority: Medium-High.

**GUI and DCL:**
- What's not tested: all five dialogs, callback routing (`gui-request`, `gui-op`, `lt-gui-run`, `lt-gui-quad-run`), cancellation, page changes, conflict dialog, clear-all save/restore, stale DCL key failures.
- Files: `src/screens/main.lsp`, `src/screens/station.lsp`, `src/screens/pld.lsp`, `src/screens/kl.lsp`, `src/screens/layers.lsp`, `src/screens/conflict.lsp`, `src/screens/snapshot.lsp`, `src/hoang_566.dcl`
- Risk: Unreachable operations or lost settings after a DCL/Lisp mismatch.
- Priority: Medium.

**Loader and path resolution:**
- What's not tested: explicit root vs `findfile` vs registry history, conflicting roots, missing module preflight, partial load failure, `load` returning nil, DCL discovery precedence, paths with spaces/Unicode.
- Files: `src/hoang_566.lsp`, `src/screens/main.lsp:12-59`
- Risk: The tool does not load, loads a stale copy, or loads only part of the module set.
- Priority: Medium-High.

**Fatal error and cache behavior:**
- What's not tested: every `h566-stop` branch (`src/utils/entities.lsp:21-23` and 12 call sites), ENAME cache validity across drawing switches, malformed/rejected snapshot behavior.
- Files: `src/utils/entities.lsp`, `src/inputs/keys.lsp`, `src/screens/snapshot.lsp`, `src/functions/quantity-shapes.lsp`
- Risk: AutoCAD exits unexpectedly or stale entity references are used.
- Priority: High for the fatal path, Medium for caches.

---

*Concerns audit: 2026-10-31*
