#!/usr/bin/env python3
"""Check native layer keys; --native EXE also runs isolated scratch AutoCAD.

The native check runs the actual reader/visibility functions in LISPSYS=1 and 0.
Core Console has no ActiveX, so only object/COM access is stubbed: in legacy mode
COM returns '?' for the fixture's Vietnamese names, as in the user's log. Native
entget/tblsearch/ssget and scratch entities are real. This is NOT AutoCAD 2020 UAT.
--baseline tests the HEAD reader without changing or stashing the working tree.
"""

import argparse
import re
import subprocess
import sys
import tempfile
from pathlib import Path

sys.dont_write_bytecode = True
sys.path.insert(0, str(Path(__file__).resolve().parent))
from check_drawing_inputs import ROOT, SRC, check_encoding_and_balance, form_at, load

ENTITIES = SRC / "utils" / "entities.lsp"
GEOMETRY = SRC / "functions" / "geometry-core.lsp"


def definition(text, name):
    match = re.search(r"\(defun\s+" + re.escape(name) + r"(?=[\s()])", text, re.I)
    assert match, f"definition {name} missing"
    return form_at(text, match.start())


def run_native(console, reader):
    work = Path(tempfile.mkdtemp(prefix="h566-layer-check-"))
    user = work.name.replace("-", "_")
    functions = "\n".join([
        reader,
        *(definition(load(ENTITIES), name) for name in
          ("cp-lay-visible-p", "cp-output-layer-p", "cp-source-visible-p")),
        definition(load(GEOMETRY), "cp-lay-bad"),
    ])
    fixture = r'''
(vl-load-com)
;; These COM stubs exist only in a separate, disposable Core Console process.
(defun h566-object (en) (if (and en (entget en)) en))
(defun vla-get-Layer (obj / name)
  (setq name (cdr (assoc 8 (entget obj))))
  (if (and (= 0 (getvar "LISPSYS")) (member name names)) "H566_TEST_?" name))
(defun vla-get-Visible (obj)
  (if (equal 1 (cdr (assoc 60 (entget obj)))) :vlax-false :vlax-true))
(defun test-source (name flags color invisible)
  (entmake (list '(0 . "LAYER") '(100 . "AcDbSymbolTableRecord")
    '(100 . "AcDbLayerTableRecord") (cons 2 name) (cons 70 flags)
    (cons 62 color) '(6 . "Continuous")))
  (entmake (list '(0 . "LINE") (cons 8 name) (cons 60 invisible)
    '(10 0.0 0.0 0.0) '(11 1.0 0.0 0.0)))
  (entlast))
(defun test-check (label ok)
  (setq checks (1+ checks))
  (if (not ok) (setq failures (cons label failures))))
(setq result (vl-catch-all-apply '(lambda (/ n a b off locked hidden ascii marker ed ss)
  (setq names nil checks 0 failures nil n 7845)
  (repeat 5
    (setq names (cons (strcat "H566_TEST_"
      (if (= 0 (getvar "LISPSYS")) (strcat "\\U+" (nth (/ (- n 7845) 2)
        '("1EA5" "1EA7" "1EA9" "1EAB" "1EAD"))) (chr n))) names) n (+ n 2)))
  (setq a (test-source (nth 0 names) 0 7 0)
        b (test-source (nth 1 names) 1 7 0)
        off (test-source (nth 2 names) 0 -7 0)
        locked (test-source (nth 3 names) 4 7 0)
        hidden (test-source (nth 4 names) 0 7 1)
        ascii (test-source "H566_TEST_ASCII" 0 7 0)
        marker (test-source "H566_VONGTRON" 0 7 0)
        ed (h566-read a '(8)))
  (test-check "exact-native-key" (equal (cdr (assoc 8 ed)) (cdr (assoc 8 (entget a)))))
  (test-check "native-lookup" (tblsearch "LAYER" (cdr (assoc 8 ed))))
  (test-check "distinct-unicode-keys" (not (equal (cdr (assoc 8 ed))
    (cdr (assoc 8 (h566-read b '(8)))))))
  (test-check "visible-unicode" (cp-source-visible-p a))
  (test-check "editable-unicode" (not (cp-lay-bad (cdr (assoc 8 ed)))))
  (test-check "frozen-refused" (not (cp-source-visible-p b)))
  (test-check "off-refused" (not (cp-source-visible-p off)))
  (test-check "locked-readable" (cp-source-visible-p locked))
  (test-check "locked-not-editable" (cp-lay-bad (cdr (assoc 8 (h566-read locked '(8))))))
  (test-check "invisible-refused" (not (cp-source-visible-p hidden)))
  (test-check "ascii-readable" (cp-source-visible-p ascii))
  (test-check "marker-refused" (not (cp-source-visible-p marker)))
  (test-check "missing-refused" (not (cp-lay-visible-p "H566_TEST_MISSING")))
  (setq ss (ssget "_X" (list (assoc 8 ed))))
  (test-check "native-selection" (and ss (ssmemb a ss) (not (ssmemb b ss))))
  (if failures (strcat "FAIL " (vl-prin1-to-string (reverse failures)))
    (strcat "PASS " (itoa checks) " checks; LISPSYS=" (itoa (getvar "LISPSYS"))))) nil))
(setq out (open test-result "w"))
(write-line (if (vl-catch-all-error-p result)
  (strcat "ERROR " (vl-catch-all-error-message result)) result) out)
(close out)
(princ)
'''
    (work / "checks.lsp").write_bytes(("﻿" + functions + fixture).replace("\r\n", "\n")
                                    .replace("\n", "\r\n").encode("utf-8"))

    def launch(label, commands):
        script = work / f"{label}.scr"
        script.write_text(commands + "\n_.QUIT\n_Y\n\n", encoding="ascii")
        command = [str(console), "/isolate", user, str(work / "profile"),
                   "/s", str(script), "/l", "en-US"]
        proc = subprocess.run(command, cwd=work, stdout=subprocess.PIPE,
                              stderr=subprocess.STDOUT, timeout=120)
        (work / f"{label}.log").write_bytes(proc.stdout)
        assert proc.returncode == 0, f"Core Console exit {proc.returncode}; evidence: {work}"

    launch("init", '(setvar "LISPSYS" 1)')
    results = []
    for mode in (1, 0):
        result_file = work / f"mode{mode}.txt"
        launch(f"mode{mode}", f'(setq test-result "{result_file.as_posix()}")\n'
               f'(load "{(work / "checks.lsp").as_posix()}")\n(setvar "LISPSYS" 0)')
        assert result_file.exists(), f"Native result missing; evidence: {work}"
        result = result_file.read_text(encoding="ascii").strip()
        print(result)
        results.append(result == f"PASS 14 checks; LISPSYS={mode}")
    print(f"Native evidence: {work}")
    assert all(results), "Native layer check failed (COM is simulated, native APIs are real)"


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--native", type=Path, help="Path to accoreconsole.exe")
    parser.add_argument("--baseline", action="store_true", help="Run the HEAD reader natively")
    args = parser.parse_args()
    assert not args.baseline or args.native, "--baseline requires --native"
    check_encoding_and_balance()
    text = load(ENTITIES)
    if args.baseline:
        text = subprocess.check_output(["git", "show", "HEAD:src/utils/entities.lsp"],
                                       cwd=ROOT).decode("utf-8-sig")
    reader = definition(text, "h566-read")
    if not args.baseline:
        assert "((= code 8) (cdr (assoc 8 (entget en))))" in reader, \
            "Layer keys must come from native DXF, not lossy COM"
        assert "(vla-get-Layer obj)" not in reader, "Lossy COM layer read returned"
        print("PASS offline source contract; not AutoCAD acceptance")
    if args.native:
        run_native(args.native.resolve(), reader)
    return 0


if __name__ == "__main__":
    sys.exit(main())
