# Testing Patterns

**Analysis Date:** 2026-10-31

## Test Framework

**Runner:**
- Not detected. There is no test runner, no package manifest, no `pytest`/`uv` project,
  no CI workflow, and no `tests/` directory in this checkout.
- The only in-repo test mechanism is a set of AutoLISP `*-demo` self-check functions that
  execute at module load time through the entry manifest `*H566-MODULES*`
  (`src/hoang_566.lsp:194-240`).
- `.planning/config.json:53` configures
  `"test_command": "PYTHONUTF8=1 uv run python -m pytest -q --tb=short"`, but no pytest
  tests, `pyproject.toml`, or `uv.lock` exist in the repository.

**Assertion Library:**
- None. Assertions are plain AutoLISP predicates: `and`/`or` chains compared against `T`
  and `nil`, and `equal` with an explicit tolerance for floats.

**Run Commands:**
- Embedded demos run automatically when the modules load:
  ```text
  APPLOAD  C:/h566/hoang_566.lsp     ; then type H566 for the GUI
  ```
  This is a manual host step; it cannot be run from this repository.
- Documented but unavailable in this checkout (`README.md:203-246`):
  ```bash
  uv run --no-sync python -X utf8 scripts/check_cpdg_boundary.py --layout-only
  uv run --no-sync python -X utf8 scripts/check_kl_export.py --gui-routing-only
  uv run --no-sync python -X utf8 scripts/check_cpdg_boundary.py
  uv run --no-sync python -X utf8 scripts/check_kl_export.py
  uv run --no-sync python -X utf8 scripts/check_low_line.py
  uv run --no-sync python -X utf8 scripts/check_h566_activex.py
  uv run --no-sync python -X utf8 scripts/check_h566_registration_perf.py
  ```
  The `scripts/` directory does not exist and no `uv` project files are present.
  These commands are documentation of a harness from another checkout/commit, not a
  runnable suite here.

## Test File Organization

**Location:**
- Tests are co-located with the code they exercise, inside the same `.lsp` module.
  There is no separate test tree.

**Naming:**
- `<function>-demo`, e.g. `tb-weld-demo`, `tb-lay-list-demo`, `cpg-bind-demo`,
  `cpg-disk-demo`, `cp-inside-demo`, `cp-gui-demo`, `kg-low-end-demo`, `kg-keep-demo`,
  `tb-low-demo`, `cp-source-demo`, `cp-fix-demo`, `gui-stat-demo`.
- 12 demo definitions exist; 11 are invoked at load. `cp-source-demo`
  (`src/functions/boundary-records.lsp:28`) is called from inside `cp-fix-demo` at
  `src/functions/boundary-records.lsp:320`.

**Structure:**
```text
src/
├── functions/
│   ├── trim-repair.lsp        # tb-weld-demo, tb-lay-list-demo + load invocations
│   ├── lowline-run.lsp        # tb-low-demo
│   ├── kg-chain.lsp           # kg-low-end-demo, kg-keep-demo
│   ├── csv-parse.lsp          # cpg-bind-demo, cpg-disk-demo
│   ├── geometry-core.lsp      # cp-inside-demo
│   ├── geometry-zoom.lsp      # cp-gui-demo
│   └── boundary-records.lsp   # cp-fix-demo (calls cp-source-demo)
└── screens/
    └── station.lsp            # gui-stat-demo
```

## Test Structure

**Suite Organization:**
Each demo is a `defun` that builds literal inputs, calls the function under test, and
prints a single failure line. It is followed immediately by a guarded load-time invocation.

```lisp
;; src/functions/trim-repair.lsp:3-34
(defun tb-weld-demo (/ c pts)
  (setq c (tb-weld-link
            (list
              (list '(a) '((0.0 0.0 0.0) (1.0 0.0 0.0)) 1.0)
              (list '(b) '((2.0 1.0 0.0) (1.0 0.0 0.0)) 1.4)
              (list '(c) '((2.0 1.0 0.0) (3.0 1.0 0.0)) 1.0))
            0.05))
  (setq pts (if (= (length c) 1) (cadr (car c)) nil))
  (if (and pts (= (length pts) 4) ...)
    T
    (princ "\ntb-weld-demo failed"))
  ...)

(if (vl-catch-all-error-p (vl-catch-all-apply 'tb-weld-demo nil))
  (princ "\ntb-weld-demo failed"))
```

A compact multi-assertion variant uses one `or` of negated checks
(`src/functions/geometry-zoom.lsp:240-265`):

```lisp
(defun cp-gui-demo (/ recs)
  (setq recs (list (list "LDX" 0.0 0.0 4.0 3.0) ...))
  (if (or (/= (cp-gui-join nil) "")
          (/= (cp-gui-join (list "A")) "A")
          (not (equal (cp-role-pts recs "LDX")
                      (list (list 2.0 1.5 0.0) (list 102.0 1.5 0.0))))
          ...)
    (princ "\ncp-gui-demo failed")
  )
)

(if (vl-catch-all-error-p (vl-catch-all-apply 'cp-gui-demo nil))
  (princ "\ncp-gui-demo failed")
)
```

**Patterns:**
- Setup is inline literal data; there is no shared fixture module.
- Success is silent (`T` or no print); failure prints `\n<demo-name> failed`.
- Each demo is wrapped in `vl-catch-all-apply` so an uncaught native error is reported as
  the same `<demo-name> failed` line instead of aborting the load.
- Demos run at load, so their output appears only as lines on the AutoCAD command line
  during APPLOAD; there is no aggregate pass/fail count and no non-zero exit status.
- No teardown exists. Demos are designed to be pure; `gui-stat-demo`
  (`src/screens/station.lsp:39-54`) manually saves and restores `*GUI-LAY*` around its
  global-state assertions.

## Mocking

**Framework:** None in AutoLISP.

**Patterns:**
- Demos avoid the host by passing plain data structures to pure helpers; they do not stub
  AutoCAD commands, selections, or COM objects.
- `README.md:222-224` describes a Python harness that runs callbacks, `gui-request`,
  `gui-op`, and the `c:H566` loop while stubbing only host endpoints/boundaries. That
  harness is not present in this checkout.
- Module-level code does call host APIs during load (`vl-load-com`, `getenv`, registry reads
  in `gui-path`/`h566-loader-history`), so the load path itself is not host-free.

**What to Mock:**
- For any future automated harness, the host boundaries to stub are entity/COM access
  (`h566-object`, `h566-read`, `entmake`, `entdel`, `ssget`), dialogs
  (`load_dialog`, `new_dialog`, `start_dialog`, `action_tile`), input
  (`entsel`, `getpoint`, `getcorner`), and environment/registry persistence
  (`getenv`, `setenv`, `vl-registry-read`). These are the same seams the README's described
  harness uses.

**What NOT to Mock:**
- Pure geometry, record, CSV, and routing helpers (the current demo targets) should be
  exercised directly; mocking them would hide the logic under test.

## Fixtures and Factories

**Test Data:**
- Inline literal lists only. Representative examples:
  - weld chains in `src/functions/trim-repair.lsp:5-10`;
  - boxes/positions in `src/functions/csv-parse.lsp:169-176`;
  - role records in `src/functions/geometry-zoom.lsp:241-245`;
  - geometry corner cases in `src/functions/boundary-records.lsp:28-51`;
  - station text fixtures in `src/screens/station.lsp:39-53`.

**Location:**
- Inside the demo `defun` body; no shared fixture files or factories exist.

## Coverage

**Requirements:** None enforced. No coverage instrumentation, no thresholds, no CI gate.

**View Coverage:**
- Not applicable. The only observable signal is grep for `failed` lines in the AutoCAD
  command-line history after APPLOAD.

## Test Types

**Unit Tests:**
- 12 `*-demo` functions covering pure helpers in trim/weld, low-line, KG, CSV binding and
  disk filtering, point-in-box geometry, GUI name joining/role points, and GUI row
  counting. Coverage is spot checks, not exhaustive: 12 demos against 546 `defun` forms.

**Integration Tests:**
- Not present in this checkout. The documented Python harness claims loader tests with a
  stubbed host, layout/manifest checks, GUI routing, CSV export equivalence across 1139
  hosts, and mutation/negative cases (`README.md:205-246`), but its files are absent.

**E2E Tests:**
- Manual only. `README.md:322-342` defines an unexecuted native acceptance checklist:
  fresh AutoCAD session, APPLOAD the full 46-module tree by absolute path, verify only
  `H566` is exposed, exercise all seven GUI operations, configure `Bo K95`, run on a
  throwaway copy, verify closed clockwise rings anchored on the first layer, then UNDO and
  verify old sources/results are unchanged, and re-APPLOAD to check the snapshot guard.
  The same section states plainly that there is no evidence of a real AutoCAD run, and
  that offline PASS is not native acceptance.
- `docs/autolisp.md` is a curated bug/regression log (wrong branch, missing source,
  false success, offline-vs-native confusion), used as manual regression knowledge rather
  than an automated test suite.

## Common Patterns

**Boolean assertions:**
```lisp
(if (and local full
         (= (length (car local)) 2)
         (not (cp-in-grp right (car local))))
  T
  (progn (princ "\ncp-fix-demo failed") nil))
```
(`src/functions/boundary-records.lsp:44-51,370-374`)

**Float comparisons:**
```lisp
(not (equal (cpg-bind it (list 0.0 20.0) cells) 0.0 1e-6))
```
(`src/functions/csv-parse.lsp:172-174`)

**Host-error path testing:**
The demos simulate errors through bad input rather than by raising exceptions; the outer
`vl-catch-all-apply` is the only harness-level error assertion. There is no pattern for
asserting on `*error*` handler behavior, undo-group close, or command refusals.

## Missing Automated Coverage

The following areas have no automated test in this checkout:

- **Loader and manifest:** `src/hoang_566.lsp` root discovery, duplicate-root refusal,
  path validation, preflight, partial-load behavior. Documented layout checks are absent.
- **Public command and GUI routing:** `c:H566`, `gui-show`, `gui-request`, `gui-op`,
  the seven `h566-op-*` routes, cancel/empty-selection paths
  (`src/screens/main.lsp`, `src/screens/pld.lsp`).
- **All five action modules:** `src/actions/danhcap.lsp`, `bienk98.lsp`, `bocat.lsp`,
  `giuak98.lsp`, `dongtk.lsp`, `boundary.lsp` — no demo exercises their orchestration,
  undo ownership, sysvar restore, or `*error*` paths.
- **DAP live tracing and topology:** `src/functions/dap-trace.lsp`,
  `dap-topology.lsp`, `dap-audit.lsp`, `dap-jobs.lsp`. The README's own `case_dap_source_extent`
  claim is about an absent script and explicitly does not prove live DAP behavior.
- **Registration and station resolution:** `registration-*.lsp`, `station-*.lsp`,
  `k98-*.lsp`, `bocat-*.lsp`, `quantity-*.lsp`, `csv-export.lsp`.
- **Persistence and migration:** `src/screens/snapshot.lsp` save/load/whitelist and
  legacy conflict handling.
- **Documented invariants already drift:** `README.md:91` claims 525 `defun`; this checkout
  has 546. `README.md:82-88` names three files above the 400-line soft limit; this checkout
  also has `src/actions/bienk98.lsp` (442) and `src/functions/trim-repair.lsp` (448).
  Nothing in the repository detects this drift.

**Recommendations (not implemented):**
- Restore or check in the documented `scripts/check_*.py` harness before relying on
  `README.md` test claims.
- Add a tiny standalone AutoLISP runner that calls every `*-demo`, collects failures, and
  prints one summary line, so a load does not require reading a scrolling command line.
- Add negative-case demos for the refusal paths that currently have prose-only coverage
  (`docs/autolisp.md`).

## Manual / Host Application Testing

There is no automated substitute for AutoCAD execution. Per `README.md:322-342`, native
verification must be done by the user on a disposable copy in a fresh session:

1. Copy the contents of `autolisp/` (entry, DCL, and all 46 module files preserving
   subdirectories) to a target such as `C:/h566/`; APPLOAD `hoang_566.lsp`.
2. Confirm `H566` is the only public command and that the Vietnamese dialogs render.
3. Exercise the seven GUI operations, cancel angle/region picks, and check snapshot state.
4. Configure `Bo K95` order; verify each section anchors on the first layer and closes
   clockwise from source edges; then UNDO and confirm old sources/results are unchanged.
5. APPLOAD again and verify the `*H566-GUI-LOADED*` snapshot guard keeps session values.

Encoding is part of testability: every `src/` `.lsp`/`.dcl` file is UTF-8 with a BOM and
CRLF, and `README.md:169-170` requires that for Vietnamese text to display. A tool or
editor that rewrites the BOM/newlines can break display behavior even if the Lisp is valid.

---

*Testing analysis: 2026-10-31*
