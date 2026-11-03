#!/usr/bin/env python3
"""Check portable LSP literals and optionally smoke APPLOAD in isolated AutoCAD.

DCL stays UTF-8 (supported since AutoCAD 2013). Core Console cannot show DCL;
this checks actual module loading, callback evaluation and station parsing, not
GUI/drawing UAT on a real older AutoCAD release.
"""

import argparse
import re
import subprocess
import sys
import tempfile
from pathlib import Path

sys.dont_write_bytecode = True
sys.path.insert(0, str(Path(__file__).resolve().parent))
from check_drawing_inputs import ROOT, SRC, check_encoding_and_balance, load

TOKENS = re.compile(r';[^\r\n]*|"(?:\\.|[^"\\])*"')

CHECKS = r'''
(defun source-check (name ok)
  (setq checks (1+ checks))
  (if (not ok) (setq failures (cons name failures))))
(defun action_tile (key value) (setq callbacks (cons (cons key value) callbacks)))
(defun done_dialog (code) code)
(setq checks 0 failures nil callbacks nil)
(source-check "entry-loaded" *H566-LOAD-OK*)
(source-check "manifest" (= 46 (length *H566-MODULES*)))
(source-check "public-command" (member "C:H566" (atoms-family 1)))
(source-check "common-key" (member "L\U+00FD tr\U+00ECnh" (gui-common-keys)))
(source-check "row-key" (equal (tb-noi-lab) "\U+0110\U+01B0\U+1EDDng hi\U+1EC7n tr\U+1EA1ng"))
(station-gui-actions)
(eval (read (cdr (assoc "f_lytrinh" callbacks))))
(source-check "station-callback" (equal *GUI-REQ* '("station" "L\U+00FD tr\U+00ECnh" "pick")))
;; The protocol uses string actions; assert that exact production shape too.
(source-check "station-action" (equal (nth 2 *GUI-REQ*) "pick"))
(gui-actions)
(eval (read (cdr (assoc "f_noinet" callbacks))))
(source-check "drawing-callback" (equal *GUI-REQ* (list "pld" (tb-noi-lab) "layers")))
(lt-gui-actions)
(eval (read (cdr (assoc "f_kl" callbacks))))
(source-check "quantity-callback" (equal *GUI-REQ* '("kl" "KL" "layers")))
(source-check "station-ascii" (equal (cpg-station-m "Km35+539.98") 35539.98 1e-8))
(source-check "station-unicode-prefix" (equal (cpg-station-m "L\U+1EC7 Km35+539.98") 35539.98 1e-8))
(source-check "station-unicode-suffix" (equal (cpg-station-m "Km35+539.98 L\U+1EC7") 35539.98 1e-8))
(source-check "station-unicode-bare" (equal (cpg-station-m "L\U+1EC7 35539.98") 35539.98 1e-8))
(source-check "station-short-escape" (equal (cpg-flat (strcat "Km35+539.98" (chr 92) "U")) "Km35+539.98"))
(source-check "snapshot-data-roundtrip" (equal (read (vl-prin1-to-string (gui-common-keys))) (gui-common-keys)))
(setq f (open test-result "w"))
(write-line (if failures (strcat "FAIL " (vl-prin1-to-string (reverse failures)))
  (strcat "PASS " (itoa checks) " checks; LISPSYS=" (itoa (getvar "LISPSYS")))) f)
(close f)
(princ)
'''


def run_native(console):
    work = Path(tempfile.mkdtemp(prefix="h566-source-check-"))
    profile = work / "profile"
    checks = work / "checks.lsp"
    checks.write_text(CHECKS, encoding="ascii")

    def launch(label, commands):
        script = work / f"{label}.scr"
        script.write_text(commands + "\n_.QUIT\n_Y\n\n", encoding="ascii")
        proc = subprocess.run([str(console), "/isolate", work.name, str(profile),
                               "/s", str(script), "/l", "en-US"], cwd=work,
                              stdout=subprocess.PIPE, stderr=subprocess.STDOUT, timeout=120)
        (work / f"{label}.log").write_bytes(proc.stdout)
        assert proc.returncode == 0, f"Console exit {proc.returncode}; {work}"

    launch("init", '(setvar "LISPSYS" 1)')
    for mode in (1, 0):
        result = work / f"mode{mode}.txt"
        launch(f"mode{mode}", f'(setq *H566-LOAD-ROOT* "{SRC.as_posix()}")\n'
               f'(load "{(SRC / "hoang_566.lsp").as_posix()}")\n'
               f'(setq test-result "{result.as_posix()}")\n'
               f'(load "{checks.as_posix()}")\n(setvar "LISPSYS" 0)')
        assert result.exists(), f"Missing native result; evidence: {work}"
        outcome = result.read_text(encoding="ascii").strip()
        print(outcome)
        assert outcome == f"PASS 15 checks; LISPSYS={mode}", f"{outcome}; {work}"
    print(f"Full-loader evidence: {work}")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--native", type=Path, help="Path to accoreconsole.exe")
    args = parser.parse_args()
    check_encoding_and_balance()
    for path in SRC.rglob("*.lsp"):
        for match in TOKENS.finditer(load(path)):
            if match.group().startswith('"'):
                assert match.group().isascii(), f"{path}: nonportable UTF-8 literal"
    print("PASS portable source literals; GUI/real older AutoCAD UAT not run")
    if args.native:
        run_native(args.native.resolve())
    return 0


if __name__ == "__main__":
    sys.exit(main())
