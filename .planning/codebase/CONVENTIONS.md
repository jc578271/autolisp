# Coding Conventions

**Analysis Date:** 2026-10-31

## Scope

This document describes the conventions actually used by the AutoLISP sources under `src/`.
It is a descriptive map for future edits, not a lint specification: there is no linter,
formatter, or CI configuration in the repository. Where the codebase is internally
inconsistent, the inconsistency is called out and a recommendation is marked as such.

Inventory observed in this checkout: 46 `.lsp` modules plus the entry `src/hoang_566.lsp`
and dialog `src/hoang_566.dcl`; 546 `defun` forms; exactly one public command, `c:H566`
(`src/screens/main.lsp:136`). `others/cdx.lsp` is an unloaded third-party sample
(`free lisp from cadviet.com` header) and does not follow these conventions.

## Naming Patterns

**Files:**
- Lowercase kebab-case feature names: `quantity-parse.lsp`, `k98-layers.lsp`, `bocat-pack.lsp`, `dap-topology.lsp`.
- Directory encodes the module role: `inputs/`, `screens/`, `actions/`, `functions/`, `utils/`.
- Entry point and dialog keep the product name: `src/hoang_566.lsp`, `src/hoang_566.dcl`; they must stay next to each other.
- One feature module per file; file name rarely matches a single function name.

**Functions:**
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
  `h566-op-morongbienk98`, `h566-op-danhcap`, `h566-op-cpdg`, `h566-op-dongtk`,
  `h566-op-bok98`, `h566-op-bolopdap`, plus the non-GUI bodies `h566-op-bocat`,
  `h566-op-cpdgx`. Routing lives in `src/screens/pld.lsp:31`.
- Loader helpers use an explicit `h566-loader-*` namespace: `h566-loader-text-p`,
  `h566-loader-root`, `h566-loader-plan`, `h566-loader-load-all` in `src/hoang_566.lsp`.

**Variables:**
- Global/session state is wrapped in asterisks: `*GUI-LAY*`, `*GUI-ROWS*`, `*CPDG-RAD*`,
  `*LT-KL*`, `*H566-MODULES*`, `*H566-LOAD-ROOT*`, `*H566-LOAD-OK*`.
- Most globals are uppercase, but a minority are lowercase (`*cp-quiet*`, `*cp-in-err*`,
  `*tb-gap*`, `*tb-lids*`, `*tb-made*`, `*tb-low-diag*`). Follow the local majority in the
  file being edited; do not rename existing globals casually because proofs and demos read them.
- Locals are short lowercase abbreviations declared after `/` in the parameter list:
  `en`, `ed`, `obj`, `ss`, `it`, `recs`, `out`, `res`, `p1`, `p2`, `box`, `zone`.
- Long orchestrators declare many locals, one per concept, wrapped over multiple lines;
  `cp-bo-run` in `src/actions/boundary.lsp:31` declares roughly 50 locals across five lines.
- Loop counters are single letters (`i`, `n`, `s`, `e`); collection results are `out`, `acc`,
  `keep`, `made`, `res`.

**DCL tile keys:**
- Lowercase snake_case with a role prefix: `tab_station`, `tab_pld`, `tab_kl`,
  `f_lytrinh`, `f_kl`, `op_cpdg`, `op_bolopdap`, `v_dx`, `c_lt`, plus plain
  `run`, `close`, `clear_all`, `layers`. See `src/hoang_566.dcl`.
- Dialog names are `<purpose>_gui` (`kcs_gui`, `lt_gui`, `layers_gui`, `station_gui`),
  with `common_conflict` for the modal migration prompt.

**Data shapes (no static types):**
- Entity field reads return a DXF-style assoc list: `((8 . "LAYER") (10 1.0 2.0 0.0))`,
  produced by `h566-read` in `src/utils/entities.lsp:62`.
- Record tuples are plain lists indexed with `nth`; their layout is documented in the
  comment above the producer, e.g. `cp-reg-recs` and the `("ok" ring)` comment in
  `src/functions/quantity-parse.lsp:196`.
- Points are `(x y z)`; boxes are `(x0 y0 x1 y1)`; units are metres with Z `0.0` for 2D work.
- Status tuples are `("ok" payload)` / `("err" message)`; ownership tuples are
  `(list owned sent)` as returned by `cp-undo-close` in `src/actions/boundary.lsp:10`.

## Code Style

**Formatting:**
- Two-space indentation. No tabs and no trailing whitespace anywhere in `src/`
  (verified across all 48 `.lsp`/`.dcl` files).
- CRLF line endings and a UTF-8 BOM at the start of every `src/` `.lsp` and `.dcl` file.
  This is a hard functional requirement for Vietnamese text per `README.md:169-170`,
  not a cosmetic choice. `others/cdx.lsp` is the sole non-BOM file.
- Long lines are accepted rather than wrapped aggressively; the longest observed line is
  215 characters (`src/functions/boundary-records.lsp:232`). Multiline calls indent
  continuation arguments two spaces.
- Two closing-parenthesis styles coexist and are mixed even inside one project:
  - closing paren on its own line (`src/functions/trim-weld.lsp` has 86 such lines,
    `src/functions/csv-export.lsp` 83, `src/functions/trim-repair.lsp` 92);
  - compact close on the last datum (`src/utils/entities.lsp` has only 6 own-line closes,
    `src/actions/boundary.lsp` 67).
  Recommendation: match the file you are editing; do not reformat existing blocks.
- `cond` clause style is likewise mixed: 73 spaced clauses (`( (test) body )`) and
  44 compact clauses (`((test) body)`). Both appear in the same file
  (`src/screens/main.lsp` uses the spaced form, `src/functions/dap-trace.lsp` the compact form).
- Blank line at end of file is common (`actions/bocat.lsp`, `actions/giuak98.lsp`,
  `functions/dap-audit.lsp`, `screens/kl.lsp`, `screens/main.lsp` end with an extra blank
  line). `README.md:230-236` explicitly says this original trivia is preserved rather than cleaned.

**Linting:**
- No linter, formatter, editorconfig, or CI config exists. Formatting is enforced only by
  review and by the (absent) Python proof scripts referenced in `README.md`.

**Editing policy (from project docs):**
- `README.md:225-236,313-319` requires preserving original source strings, comments,
  spacing, and trivia except for an explicit allowlist; do not normalize
  LF to CRLF beyond the documented conversion, and do not "clean up" warnings.

## Import Organization

- Not applicable in the conventional sense: modules do not `load` or `require` each other.
  Wiring is the ordered manifest `*H566-MODULES*` in `src/hoang_566.lsp:194-240`.
- Every top-level definition must exist before any startup invocation because AutoLISP
  resolves calls at call time (`README.md:127-131`). Adding a module means appending it to
  the manifest in an order that satisfies call-time dependencies, including quoted targets.
- The loader preflights all module paths before loading any file; a missing module loads
  nothing (`h566-loader-plan`, `src/hoang_566.lsp:145`).
- No path aliases or package namespaces. All symbols share one global namespace, so the
  subsystem prefix is the only isolation mechanism.
- `(vl-load-com)` appears at `src/hoang_566.lsp:27` and again at `src/utils/entities.lsp:1`;
  modules otherwise assume COM is loaded.

## Error Handling

**Patterns:**
- Wrap native/COM calls in `vl-catch-all-apply` and test `vl-catch-all-error-p`:
  205 `vl-catch-all` occurrences across 33 files. This includes `getvar`/`setvar`,
  `ssget`, `entsel`, `getpoint`, `entmake`, `setenv`, `read`, `load`, and `vla-*` calls.
- Every action orchestrator installs a local `*error*` handler, saving the previous one in
  `olderr`, and restores `(setq *error* olderr)` both in the handler and on the normal path:
  `src/actions/dongtk.lsp:9-26` and `:125`, `src/actions/boundary.lsp:41-70` and `:540`,
  `src/actions/bienk98.lsp:42`, `src/actions/bocat.lsp:10`, `src/actions/danhcap.lsp:11`,
  `src/actions/giuak98.lsp:10`. The handler clears GUI globals, closes the owned undo group,
  restores `OSMODE`/`CMDECHO`/`HPGAPTOL`, and suppresses `CANCEL`/`QUIT` via
  `wcmatch` (6 sites).
- Catastrophic read failures call `h566-stop` (`src/utils/entities.lsp:21`), which prints
  `H566 dừng an toàn: <reason>` and calls `(exit)`. There are 13 call sites, all in
  `src/utils/entities.lsp`. This terminates command execution rather than returning an error.
- Read-only pipelines return `("ok" ...)` / `("err" ...)` tuples instead of throwing;
  callers stop before writing files on `"err"` (22 sites, mostly in
  `src/functions/quantity-parse.lsp`, `quantity-rows.lsp`, `quantity-shapes.lsp`).
- Recoverable user-input refusals print a Vietnamese `princ` line beginning with `\n`
  and the operation name, and return `nil`/no-op; nothing is written partially.
  Example: `src/functions/snapshot.lsp` save failure at `:72-75`.
- `alert` is reserved for blocking/modal conditions (13 uses), e.g. refusing a BLOCK sample
  in `src/functions/snapshot.lsp:225`.
- Validation helpers centralize trust-boundary checks: `h566-loader-text-p`,
  `h566-radius-p` (`src/functions/registration-record.lsp:6`), `cp-lay-bad`
  (`src/functions/geometry-core.lsp:235`), `cp-source-visible-p` and
  `cp-output-layer-p` (`src/utils/entities.lsp:159-176`), `cp-retry-p`
  (`src/functions/station-resolve.lsp:227`).
- Loader errors: `vl-catch-all-apply 'load` stops later modules, leaves
  `*H566-LOAD-OK*` nil, and does not roll back modules already loaded
  (`src/hoang_566.lsp:162-175`). `load` returning nil is not treated as an error.

**Recommendation:** new code should follow the same `vl-catch-all-apply` + explicit
`vl-catch-all-error-p` branch; do not introduce bare native calls that can abort a command.

## Logging

**Framework:** `princ` to the AutoCAD command line. No file logging, levels, or logger module.

**Patterns:**
- Prefix messages with `\n` and a stable component tag:
  `\nH566: ...`, `\nH566 dừng an toàn: ...`, `\nCPDG dừng vì lỗi: ...`,
  `\nVẽ dóng TK dừng...`, `\nChưa chọn vùng...`.
- Timing diagnostics use `h566-perf` (`src/functions/lowline-run.lsp:234`), which prints
  `[H566 time] <label>: <n>s` when a label is given and silently accumulates when nil.
  Labels are slash-delimited phases: `"DAP/gom-net"`, `"KL/doc-hop-nguon-KL"`,
  `"XH/gui-va-hieu-chuan-TextTK"`.
- `*cp-quiet*` suppresses non-essential CPDG/DAP progress messages during DAP runs
  (`src/actions/boundary.lsp:41`, `src/functions/geometry-zoom.lsp:218`).
- `alert` is used when the user must acknowledge (not for logging).
- Messages are Vietnamese; a few are ASCII-only Vietnamese
  (`"Da chon layer H566_vongtron ..."` in `src/functions/snapshot.lsp:231`). Do not assume
  every message contains diacritics.

## Comments

**When to Comment:**
- Nearly every non-trivial `defun` is preceded by a `;;` block that names the function,
  states what it returns, and documents the reason for the approach:
  `;; tb-along returns (gap along) for the closest point of pt on segs.`
  (`src/functions/trim-weld.lsp:3`).
- Comments document invariants, refusal rules, and data-shape positions, especially
  `nth`/`car`/`cadr` tuple layouts and `nil` semantics, e.g.
  `;; job[4] only keeps real atoms` style notes in `src/functions/dap-trace.lsp` and the
  long shape comment above `ltq-st-col` in `src/functions/quantity-rows.lsp:48-53`.
- Inline `;;` comments mark subtle branch conditions (64 inline comments).
- Module headers use a `;; ----` banner for most feature modules
  (`src/functions/geometry-core.lsp:1-11`, `src/functions/trim-select.lsp:1-11`,
  `src/functions/kg-chain.lsp:1-9`, `src/functions/quantity-parse.lsp:1-7`), but several
  modules have no header at all (`src/functions/csv-export.lsp`, `src/screens/kl.lsp`,
  `src/screens/main.lsp` has one). Header text can be stale: it still refers to removed
  commands `c:CPDG`, `c:DANHCAP`, `c:BIENK98`, while only `c:H566` is defined today.
- Deliberate simplifications are marked `;; ponytail:` with the ceiling and upgrade path
  (27 occurrences), e.g. `src/functions/dap-trace.lsp:80`
  (`station-local pairwise noding is O(E^2); add a spatial index only for dense sections`).
  Preserve these markers when editing; they are the project's shortcut ledger.
- Only `;;` is used; there are zero single-`;` and zero triple-`;;;` comments in `src/`.

**JSDoc/TSDoc:** not applicable. Functions do not use in-body docstrings; documentation is
in the comment block above the `defun`.

**Language:** code comments are English; user-visible strings and DCL labels are Vietnamese.
Keep new comments English and new UI messages Vietnamese.

## Function Design

**Size:**
- Most helpers are 5-40 lines with one purpose.
- A few stateful orchestrators are very large and intentionally not split:
  `cp-bo-run` in `src/actions/boundary.lsp:31` (~515 lines), `kb-extend-run` in
  `src/actions/bienk98.lsp:33` (~400), `cpg-export` in `src/functions/csv-export.lsp:17`
  (~364), `ltq-report` in `src/functions/quantity-rows.lsp:6` (~261).
  `README.md:82-88` states a soft 200-400 line target per module and names three
  exceptions; do not split a stateful function just to hit a line count.

**Parameters:**
- Positional only; optional working variables are declared after `/`. There are no
  keyword, rest, or optional parameters.
- Functions that need many outputs mutate globals or return a tuple/list instead of
  taking out-parameters.

**Return Values:**
- Predicates return `T` or `nil` (`h566-live-p`, `cp-lay-visible-p`, `tb-blocked-p`).
- Success/failure commands return counts or `T`/`nil`; refusal returns `nil`.
- Multi-value helpers return tuples like `(list owned sent)` or `(list "ok" data)`.
- `nil` is meaningful and is documented ("nil means the column cannot be proven from
  current evidence", `src/functions/quantity-rows.lsp:53`).

**Control flow:**
- No `let`, `let*`, `when`, `unless`, `setf`, or `incf` anywhere (verified 0 occurrences).
  Use `setq` for locals declared in the parameter list, `if`/`progn` for branching,
  `cond` for dispatch, `foreach`/`while` for iteration.
- Functional helpers are used sparingly: `mapcar` (49), `vl-sort` (34, always with
  `(function (lambda ...))`), `vl-some` (13), `lambda` (42).
- Recursion is avoided; graph walks use explicit stacks/queues and `while`
  (e.g. `cp-dap-trace-walk`).

## Module Design

**Exports:**
- All top-level `defun`s are global; there is no privacy mechanism. Treat the prefix as
  the API boundary. Adding an unprefixed or cross-prefix helper leaks into the global namespace.

**Barrel Files:**
- None. The entry manifest is the only aggregation point. `screens/main.lsp` is the
  command and routing hub, not a re-exporter.

**Load-time behavior:**
- Modules perform load-time work in a fixed order: `(vl-load-com)` in the entry and in
  `src/utils/entities.lsp`, top-level globals init in `src/functions/geometry-zoom.lsp:17`,
  eleven demo invocations, and `(gui-snap-once)` at the end of `src/functions/csv-export.lsp:412`.
  Keep startup forms at module top level and respect call-time dependencies.
- Public surface discipline: only `defun c:H566`. GUI callbacks route through
  `gui-request` (literal page/field/action tuples) and `gui-op` validates the key list
  before dispatch (`src/screens/pld.lsp:31-64`).

**State:**
- Session state lives in global `*...*` variables. GUI settings persist through the
  environment key `H566_GUI_SETTINGS_V1`, written with `vl-prin1-to-string` and read back
  with `read` plus a strict whitelist in `gui-snap-ok` (`src/screens/snapshot.lsp:83-133`).
  Never evaluate stored text directly; follow the existing validate-then-assign flow.

**Dialog (DCL) design:**
- `start_dialog` return codes are a protocol: `0` close, `4` page change, `5` request.
  The request is a three-element list `(page field action)` consumed in
  `src/screens/main.lsp:160-190`. New callbacks should use `gui-request` rather than
  embedding logic in `action_tile` strings.
- Each page has a fill/actions pair (`gui-fill`/`gui-actions`, `lt-gui-fill`/`lt-gui-actions`,
  `station-gui-fill`/`station-gui-actions`) sharing common tabs from `gui-tabs`.

## Data and Geometry Conventions

- Read entity fields through `h566-read` with an explicit code list rather than raw
  `entget`, so liveness and type checks stay centralized (`src/utils/entities.lsp:62`).
  `entmod` appears exactly once (`src/functions/bocat-records.lsp:185`); new edits should
  use native setters or `entmake` data helpers.
- Build new entities with `tb-line-data` / `tb-poly-data`
  (`src/functions/trim-select.lsp:148,208`) so layer/linetype/color/width fields are copied
  consistently. Output layers are fixed names: `566_CPDG_LDXKC`, `566_CPDG_TC`,
  `566_K98_LDXKC`, `566_K98_TC`, `566_LOPDAP`, `H566_dongtk`, `H566_VONGTRON`.
- Tolerance constants are inline literals, not named constants. Dominant values:
  `1e-6` (113 uses) for general equality, `1e-8` (57) for near-zero length/area tests,
  `1e-9` (39), `1e-4` (13). Use `equal` with tolerance for floats and compare squared
  distances where the code already does.
- Provenance is carried in XDATA key `H566REG` and is never inferred from layer or color
  alone (`src/utils/entities.lsp:89-92`, `src/functions/dap-trace.lsp`).
- Source preservation is a project rule: create copies, delete only entities proven owned
  by the current run, and refuse rather than repair silently (`README.md:121-123`,
  `docs/autolisp.md`).

## Observed Inconsistencies

These are descriptive findings, not instructions to change code:

- Parenthesis and `cond` layout is split roughly two ways across the codebase; there is no
  formatter to settle it.
- Global naming case is mixed (`*GUI-LAY*` vs `*cp-quiet*`).
- Module headers exist for many but not all modules, and several still name commands that
  no longer exist.
- `README.md:91` documents 525 `defun`; this checkout contains 546.
  `README.md:82-88` names three files over the 400-line soft limit; this checkout also has
  `src/actions/bienk98.lsp` at 442 lines and `src/functions/trim-repair.lsp` at 448 lines
  (documented as 407).
- User-facing messages mix full Vietnamese diacritics with ASCII-only Vietnamese.

---

*Convention analysis: 2026-10-31*
