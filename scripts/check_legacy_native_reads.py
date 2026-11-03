r"""Check native text/linetype/layer/H566REG reads on real Unicode entities.

Phase 1 seeds a disposable fixture DWG in a LISPSYS=1 isolated Core Console.
Non-ASCII text uses the production literal form (single-backslash \U+ escapes);
the Unicode engine turns them into real characters before saving. Phase 2
restarts a fresh isolated process, opens that DWG with /i, and runs the actual
production readers in LISPSYS=1 and 0. The legacy engine returns the same
characters as canonical native \U+ escaped strings, so the readers must preserve
those keys, not convert them to '?'.

Core Console has no ActiveX. A COM liveness stub only replaces h566-object; the
baseline run additionally stubs the COM string getters to model the reported
pre-2021 '?' conversion. That baseline emulation is a simulation, not proof of
real AutoCAD 2020 behavior; full desktop 2020 is unavailable here. --baseline
reads the HEAD definitions via git show (no stash/revert) and expects the
Unicode cases to fail while the pure-ASCII MTEXT reconstruction passes.
"""

import argparse
import re
import subprocess
import sys
import tempfile
from pathlib import Path

sys.dont_write_bytecode = True
sys.path.insert(0, str(Path(__file__).resolve().parent))
from check_drawing_inputs import (ROOT, SRC, check_encoding_and_balance, form_at,
                                  has_def, load, norm)

ENTITIES = SRC / "utils" / "entities.lsp"
RECORD = SRC / "functions" / "registration-record.lsp"


def definition(text, name):
    match = re.search(r"\(defun\s+" + re.escape(name) + r"(?=[\s()])", text, re.I)
    assert match, f"definition {name} missing"
    return form_at(text, match.start())


def read_functions(entities, record, baseline):
    parts = []
    if not baseline:
        parts += [definition(entities, name) for name in ("h566-text", "h566-ltype")]
    parts.append(definition(entities, "h566-read"))
    parts += [definition(record, name) for name in
              ("cp-reg-app", "cp-reg-app-of", "cp-reg-com-val",
               "cp-reg-xdata", "cp-reg-com-data", "cp-reg-com-ed")]
    return "\n".join(parts)


STUBS = r'''
;; Core Console has no ActiveX: h566-object is the COM liveness stub only. It
;; keeps the production gate (an ename that still has entity data) without COM.
(defun h566-object (en) (if (and en (entget en)) en))
;; Production h566-stop calls exit; here a failure must still write its result.
(defun h566-stop (msg) (setq stop-msg msg) nil)
(defun test-fill (ch n / out)
  (setq out "")
  (repeat n (setq out (strcat out ch)))
  out)
(defun test-check (label ok)
  (setq checks (1+ checks))
  (if (not ok) (setq failures (cons label failures))))
'''

# Baseline-only SIMULATION of the pre-2021 COM string bridge. It reconstructs
# MTEXT in full (chunks + final DXF 1, no truncation) and only models the
# reported lossy character conversion. The missing/dead-entity behavior of
# vla-GetXData below is simulated too (it returns empty codes/vals); it is not
# evidence about real COM, which would raise instead.
BASELINE_STUBS = r'''
(defun vlax-ename->vla-object (en) en)
(defun legacy-lossy (s / i)
  (if (vl-string-search "\\U+" s)
    "?"
    (progn
      (setq i 1)
      (while (and (<= i (strlen s)) (<= (ascii (substr s i 1)) 127)) (setq i (1+ i)))
      (if (<= i (strlen s)) "?" s))))
(defun vla-get-TextString (obj / ed txt p)
  (setq ed (entget obj))
  (setq txt "")
  (if (= (cdr (assoc 0 ed)) "MTEXT")
    (foreach p ed (if (= (car p) 3) (setq txt (strcat txt (cdr p))))))
  (setq txt (strcat txt (if (assoc 1 ed) (cdr (assoc 1 ed)) "")))
  (if (= 0 (getvar "LISPSYS")) (legacy-lossy txt) txt))
(defun vla-get-Linetype (obj / ln)
  (setq ln (cdr (assoc 6 (entget obj))))
  (if (null ln) "ByLayer" (if (= 0 (getvar "LISPSYS")) (legacy-lossy ln) ln)))
(defun vla-get-Layer (obj / ln)
  (setq ln (cdr (assoc 8 (entget obj))))
  (if (= 0 (getvar "LISPSYS")) (legacy-lossy ln) ln))
(defun vla-get-ObjectName (obj / t0)
  (setq t0 (cdr (assoc 0 (entget obj))))
  (cond ((= t0 "TEXT") "AcDbText") ((= t0 "MTEXT") "AcDbMText")
        ((= t0 "SOLID") "AcDbSolid") ((= t0 "LINE") "AcDbLine")
        ((= t0 "CIRCLE") "AcDbCircle") (T t0)))
(defun vla-GetXData (obj app cs vs / a oc ov p s)
  (setq a (cp-reg-app-of (entget obj (list app))))
  (if a
    (progn
      (setq oc (list 1001) ov (list app))
      (foreach p (cdr a)
        (setq oc (cons (car p) oc) s (cdr p)
              ov (cons (if (and (= 0 (getvar "LISPSYS")) (= (type s) 'STR))
                        (legacy-lossy s) s) ov)))
      (setq oc (reverse oc) ov (reverse ov)))
    (setq oc nil ov nil))
  (set cs oc) (set vs ov))
'''

SEED = r'''
(setvar "FILEDIA" 0)
(setvar "CMDDIA" 0)
(setq vn "Ly \U+1EC7" ltn "LT_\U+1EC7"
      chunk1 (test-fill "A" 250) chunk2 (test-fill "B" 250))
(if (not (entmake (list '(0 . "LAYER") '(100 . "AcDbSymbolTableRecord")
                    '(100 . "AcDbLayerTableRecord") (cons 2 vn)
                    '(70 . 0) '(62 . 7) '(6 . "Continuous"))))
  (error "seed LAYER"))
(if (not (entmake (list '(0 . "LTYPE") '(100 . "AcDbSymbolTableRecord")
                    '(100 . "AcDbLinetypeTableRecord") (cons 2 ltn)
                    '(70 . 0) '(3 . "Solid line") '(72 . 65)
                    '(73 . 0) '(40 . 0.0))))
  (error "seed LTYPE"))
(setq out (open "@SEEDOUT@" "w"))
(defun seed-put (key en / h)
  (setq h (cdr (assoc 5 (entget en))))
  (write-line (strcat key " " h) out)
  en)
(defun seed-mtext (tail / e)
  (if (not (entmake (append
        (list '(0 . "MTEXT") '(100 . "AcDbEntity") '(8 . "0")
              '(100 . "AcDbMText") '(10 0.0 0.0 0.0) '(40 . 2.5))
        (list (cons 3 chunk1) (cons 3 chunk2) (cons 1 tail)))))
    (error "seed MTEXT"))
  (entlast))
(seed-put "mtext-ascii" (seed-mtext (test-fill "C" 100)))
(seed-put "mtext-unicode" (seed-mtext (strcat (test-fill "C" 90) " Ly \U+1EC7")))
(if (not (entmake (list '(0 . "TEXT") '(100 . "AcDbEntity") '(8 . "0")
                    '(100 . "AcDbText") '(10 0.0 4.0 0.0) '(40 . 2.5)
                    (cons 1 "Ly \U+1EC7 tr\U+00ECnh") '(7 . "STANDARD"))))
  (error "seed TEXT"))
(seed-put "text-unicode" (entlast))
(if (not (entmake (list '(0 . "LINE") '(100 . "AcDbEntity") (cons 8 vn)
                    '(100 . "AcDbLine") '(10 0.0 0.0 0.0) '(11 1.0 0.0 0.0))))
  (error "seed LAYER LINE"))
(seed-put "line-layer" (entlast))
(if (not (entmake (list '(0 . "LINE") '(100 . "AcDbEntity") '(8 . "0")
                    '(100 . "AcDbLine") '(10 0.0 2.0 0.0) '(11 1.0 2.0 0.0))))
  (error "seed BYLAYER LINE"))
(seed-put "line-bylayer" (entlast))
(if (not (entmake (list '(0 . "LINE") '(100 . "AcDbEntity") '(8 . "0")
                    '(100 . "AcDbLine") '(10 0.0 3.0 0.0) '(11 1.0 3.0 0.0)
                    (cons 6 ltn))))
  (error "seed LTYPE LINE"))
(seed-put "line-ltype" (entlast))
(cp-reg-app)
(if (not (entmake (append
        (list '(0 . "CIRCLE") '(100 . "AcDbEntity") (cons 8 vn)
              '(100 . "AcDbCircle") '(10 0.0 6.0 0.0) '(40 . 1.0))
        (cp-reg-xdata "TAG" "S1" "G1" vn vn vn
                      '(0.0 7.0 0.0) '(0.0 6.0 0.0) 1.5))))
  (error "seed XDATA CIRCLE"))
(seed-put "reg-circle" (entlast))
(close out)
(command-s "_.SAVEAS" "" "@DWG@")
(princ)
'''

READ = r'''
(defun test-mtext (ed / txt p)
  (setq txt "")
  (foreach p ed (if (= (car p) 3) (setq txt (strcat txt (cdr p)))))
  (strcat txt (if (assoc 1 ed) (cdr (assoc 1 ed)) "")))
(defun test-unicode-p (s / i hit)
  (if (vl-string-search "\\U+" s) (setq hit T))
  (setq i 1)
  (while (and (<= i (strlen s)) (not hit))
    (if (> (ascii (substr s i 1)) 127) (setq hit T))
    (setq i (1+ i)))
  hit)
(defun test-h (key)
  (handent (cdr (assoc key test-handles))))

(defun test-run (/ mode big e ed want app)
  (setq mode (getvar "LISPSYS") checks 0 failures nil stop-msg nil)
  (setq big (strcat (test-fill "A" 250) (test-fill "B" 250) (test-fill "C" 100)))

  (setq e (test-h "mtext-ascii"))
  (test-check "mtext-ascii-full" (equal (cdr (assoc 1 (h566-read e '(1)))) big))
  (test-check "mtext-ascii-length"
    (> (strlen (cdr (assoc 1 (h566-read e '(1))))) 500))

  (setq e (test-h "mtext-unicode") want (test-mtext (entget e)))
  (test-check "mtext-unicode-full" (equal (cdr (assoc 1 (h566-read e '(1)))) want))
  (test-check "mtext-unicode-length" (> (strlen want) 500))
  (test-check "mtext-unicode-marker" (test-unicode-p want))

  (setq e (test-h "text-unicode") want (cdr (assoc 1 (entget e))))
  (test-check "text-unicode-native" (equal (cdr (assoc 1 (h566-read e '(1)))) want))
  (test-check "text-unicode-not-question"
    (not (equal (cdr (assoc 1 (h566-read e '(1)))) "?")))
  (test-check "text-unicode-marker" (test-unicode-p want))

  (setq e (test-h "line-layer") want (cdr (assoc 8 (entget e))))
  (test-check "layer-unicode-native" (equal (cdr (assoc 8 (h566-read e '(8)))) want))
  (test-check "layer-unicode-not-question"
    (not (equal (cdr (assoc 8 (h566-read e '(8)))) "?")))
  (test-check "layer-unicode-marker" (test-unicode-p want))

  (setq e (test-h "line-bylayer"))
  (test-check "linetype-bylayer-omitted" (null (assoc 6 (entget e))))
  (test-check "linetype-bylayer-value"
    (equal (cdr (assoc 6 (h566-read e '(6)))) "ByLayer"))

  (setq e (test-h "line-ltype") want (cdr (assoc 6 (entget e))))
  (test-check "linetype-named-native" (equal (cdr (assoc 6 (h566-read e '(6)))) want))
  (test-check "linetype-named-not-question"
    (not (equal (cdr (assoc 6 (h566-read e '(6)))) "?")))
  (test-check "linetype-named-marker" (test-unicode-p want))

  (setq e (test-h "reg-circle")
        want (cadr (assoc -3 (entget e '("H566REG"))))
        ed (cp-reg-com-ed e) app (cp-reg-app-of ed))
  (test-check "reg-data-complete" (equal (cp-reg-com-data e) (list T want)))
  (test-check "reg-ed-type" (equal (cdr (assoc 0 ed)) "CIRCLE"))
  (test-check "reg-ed-layer" (equal (cdr (assoc 8 ed)) (cdr (assoc 8 (entget e)))))
  (test-check "reg-app-unicode" (test-unicode-p (cdr (nth 5 app))))
  (test-check "reg-ed-app" (equal app want))
  (test-check "reg-read-minus3"
    (equal (cadr (assoc -3 (h566-read e '(8 -3)))) want))

  (setq e (test-h "line-bylayer"))
  (test-check "reg-absent-shape" (equal (cp-reg-com-data e) (list T nil)))
  (test-check "reg-absent-ed"
    (equal (cp-reg-com-ed e) (list (cons 0 "LINE") (cons 8 "0"))))

  (if (not (tblsearch "APPID" "OTHER")) (regapp "OTHER"))
  (if (not (entmake (append
        (list '(0 . "LINE") '(100 . "AcDbEntity") '(8 . "0")
              '(100 . "AcDbLine") '(10 0.0 9.0 0.0) '(11 1.0 9.0 0.0))
        (list (list -3 (list "OTHER" (cons 1000 "noise")))))))
    (error "read OTHER XDATA"))
  (test-check "reg-other-app-shape"
    (equal (cp-reg-com-data (entlast)) (list T nil)))

  (if (not (entmake (list '(0 . "LINE") '(100 . "AcDbEntity") '(8 . "0")
                          '(100 . "AcDbLine") '(10 0.0 11.0 0.0)
                          '(11 1.0 11.0 0.0))))
    (error "read dead LINE"))
  (setq e (entlast))
  (entdel e)
  (test-check "reg-invalid-nil" (null (cp-reg-com-data e)))

  (if failures
    (strcat "FAIL " (vl-prin1-to-string (reverse failures)))
    (strcat "PASS " (itoa checks) " checks; LISPSYS=" (itoa mode))))
'''

TAIL = r'''
(setq result (vl-catch-all-apply 'test-run nil))
(setq out (open test-result "w"))
(write-line (if (vl-catch-all-error-p result)
  (strcat "ERROR " (vl-catch-all-error-message result)) result) out)
(close out)
(princ)
'''


def write_lisp(path, text):
    path.write_bytes(("﻿" + text).replace("\r\n", "\n")
                     .replace("\n", "\r\n").encode("utf-8"))


def run_native(console, record_now, read_defs, baseline):
    work = Path(tempfile.mkdtemp(prefix="h566-native-reads-"))
    user = work.name.replace("-", "_")
    dwg = (work / "fixture.dwg").as_posix()

    seed = (STUBS + "\n"
            + "".join(definition(record_now, n) + "\n" for n in
                      ("cp-reg-app", "cp-reg-xdata"))
            + SEED.replace("@SEEDOUT@", (work / "seed.txt").as_posix())
                  .replace("@DWG@", dwg))
    write_lisp(work / "seed.lsp", seed)
    write_lisp(work / "checks.lsp", read_defs + "\n" + STUBS + "\n"
               + (BASELINE_STUBS if baseline else "") + READ + TAIL)

    def launch(label, commands, drawing=None):
        script = work / f"{label}.scr"
        script.write_text(commands + "\n_.QUIT\n_Y\n\n", encoding="ascii")
        command = [str(console)]
        if drawing:
            command += ["/i", drawing]
        command += ["/isolate", user, str(work / "profile"),
                    "/s", str(script), "/l", "en-US"]
        proc = subprocess.run(command, cwd=work, stdout=subprocess.PIPE,
                              stderr=subprocess.STDOUT, timeout=120)
        (work / f"{label}.log").write_bytes(proc.stdout)
        assert proc.returncode == 0, f"Core Console exit {proc.returncode}; evidence: {work}"

    launch("init", '(setvar "LISPSYS" 1)')
    launch("seed", f'(load "{(work / "seed.lsp").as_posix()}")')
    assert (work / "fixture.dwg").exists(), f"Fixture DWG not saved; evidence: {work}"
    seed_lines = (work / "seed.txt").read_text(encoding="ascii").split()
    assert len(seed_lines) == 14, f"Seed handle list incomplete; evidence: {work}"
    pairs = " ".join(f'("{seed_lines[i]}" . "{seed_lines[i + 1]}")'
                     for i in range(0, len(seed_lines), 2))
    handles = f"(setq test-handles '({pairs}))"

    results = {}
    modes = (0,) if baseline else (1, 0)
    if baseline:
        launch("set0", '(setvar "LISPSYS" 0)')
    for mode in modes:
        result_file = work / f"mode{mode}.txt"
        launch(f"mode{mode}",
               f'(setq test-result "{result_file.as_posix()}")\n{handles}\n'
               f'(load "{(work / "checks.lsp").as_posix()}")\n(setvar "LISPSYS" 0)',
               drawing=dwg)
        assert result_file.exists(), f"Native result missing; evidence: {work}"
        results[mode] = result_file.read_text(encoding="ascii").strip()
        print(results[mode])
    print(f"Native evidence: {work}")

    if baseline:
        assert results[0].startswith("FAIL"), "Baseline unexpectedly passed"
        failed = set(re.findall(r'"([^"]+)"', results[0]))
        for label in ("mtext-unicode-full", "text-unicode-native",
                      "linetype-named-native", "reg-ed-layer",
                      "reg-app-unicode", "reg-read-minus3"):
            assert label in failed, f"Baseline did not exercise {label}"
        for label in ("mtext-ascii-full", "mtext-ascii-length",
                      "linetype-bylayer-value", "reg-absent-shape",
                      "text-unicode-marker"):
            assert label not in failed, f"Baseline should pass {label}"
    else:
        for mode in modes:
            assert results[mode] == f"PASS 26 checks; LISPSYS={mode}", results[mode]


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--native", type=Path, help="Path to accoreconsole.exe")
    parser.add_argument("--baseline", action="store_true",
                        help="Read the HEAD definitions natively (legacy engine)")
    args = parser.parse_args()
    assert not args.baseline or args.native, "--baseline requires --native"
    check_encoding_and_balance()
    entities_now = load(ENTITIES)
    record_now = load(RECORD)
    read_defs = read_functions(entities_now, record_now, args.baseline)
    if args.baseline:
        entities_head = subprocess.check_output(
            ["git", "show", "HEAD:src/utils/entities.lsp"], cwd=ROOT).decode("utf-8-sig")
        record_head = subprocess.check_output(
            ["git", "show", "HEAD:src/functions/registration-record.lsp"],
            cwd=ROOT).decode("utf-8-sig")
        read_defs = read_functions(entities_head, record_head, True)
    else:
        reader = norm(definition(entities_now, "h566-read"))
        assert "(h566-text ed)" in reader and "(h566-ltype ed)" in reader
        assert "((= code 8) (cdr (assoc 8 ed)))" in reader
        assert "(cp-reg-com-data en)" in reader
        assert "(vla-get-TextString obj)" not in reader
        assert "(vla-get-Linetype obj)" not in reader
        text_helper = norm(definition(entities_now, "h566-text"))
        assert "(= (car p) 3)" in text_helper and "strcat" in text_helper
        data = norm(definition(record_now, "cp-reg-com-data"))
        assert "entget" in data and '"H566REG"' in data
        assert "vla-GetXData" not in data
        com_ed = norm(definition(record_now, "cp-reg-com-ed"))
        assert "entget" in com_ed
        assert "vla-get-Layer" not in com_ed and "vla-get-ObjectName" not in com_ed
        assert has_def(record_now, "cp-reg-com-val"), "Numeric COM conversions removed"
        print("PASS offline source contract; not AutoCAD acceptance")
    if args.native:
        run_native(args.native.resolve(), record_now, read_defs, args.baseline)
    return 0


if __name__ == "__main__":
    sys.exit(main())
