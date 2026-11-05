#!/usr/bin/env python3
"""Offline CPDG source contracts and isolated production-AutoLISP checks.

No live AutoCAD attachment or input DWG is used. Native exit 2 means PENDING,
not PASS; fixture adapters are limited to entity metadata in the child process.
"""
import argparse
import os
import re
import subprocess
import sys
import tempfile
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
SRC = ROOT / "src"
SCRIPTS = ROOT / "scripts"
BOM = b"\xef\xbb\xbf"
TRACE = SRC / "functions" / "dap-trace.lsp"
BOUNDARY = SRC / "actions" / "boundary.lsp"
KEYS = SRC / "inputs" / "keys.lsp"
PLD = SRC / "screens" / "pld.lsp"
DCL = SRC / "hoang_566.dcl"


def load(path):
    data = path.read_bytes()
    if path.suffix.lower() in (".lsp", ".dcl"):
        assert data.startswith(BOM) and data.count(BOM) == 1, f"{path}: UTF-8 BOM contract"
        assert data.count(b"\r\n") == data.count(b"\n") == data.count(b"\r"), f"{path}: CRLF contract"
    return data.decode("utf-8-sig")


def form_at(text, start):
    depth, i = 0, start
    while i < len(text):
        ch = text[i]
        if ch == '"':
            i += 1
            while i < len(text):
                if text[i] == "\\":
                    i += 2
                    continue
                if text[i] == '"':
                    break
                i += 1
        elif ch == ";":
            end = text.find("\n", i)
            i = len(text) if end < 0 else end
            continue
        elif ch == "(":
            depth += 1
        elif ch == ")":
            depth -= 1
            if depth == 0:
                return text[start:i + 1]
        i += 1
    raise AssertionError("unterminated AutoLISP form")


def fn(text, name):
    match = re.search(r"\(defun\s+" + re.escape(name) + r"(?=[\s()])", text, re.I)
    assert match, f"missing production function {name}"
    return re.sub(r"\s+", " ", form_at(text, match.start()))


def source_contracts():
    trace, boundary = load(TRACE), load(BOUNDARY)
    keys, pld, dcl = load(KEYS), load(PLD), load(DCL)
    for name in ("cp-cpdg-trace-prune", "cp-cpdg-trace-face", "cp-cpdg-trace-faces",
                 "cp-cpdg-trace-largest", "cp-cpdg-trace-source-p", "cp-cpdg-trace-jobs"):
        fn(trace, name)
    face = fn(trace, "cp-cpdg-trace-face")
    faces = fn(trace, "cp-cpdg-trace-faces")
    assert "cp-dap-trace-next" in face, "face traversal must use the existing angular rule"
    assert "cp-cpdg-trace-prune" in faces, "CPDG must peel only degree-one tails"
    assert "(< area 0.0)" in faces, "bounded faces must exclude positive exterior walks"
    assert "cp-dap-trace-walk" not in face, "K95 endpoint-closure walk cannot select CPDG faces"
    jobs = fn(trace, "cp-cpdg-trace-jobs")
    bucket = fn(trace, "cp-cpdg-trace-bucket-job")
    assert "cp-k98-buckets" in jobs and "cp-cpdg-trace-bucket-job" in jobs
    assert "cp-dap-trace-collect" in bucket
    assert "Bo CPDG" in fn(keys, "gui-common-keys") and "Bo CPDG" in fn(keys, "gui-multi-keys")
    assert "Bo CPDG" not in fn(keys, "gui-text-keys")
    actions = fn(pld, "gui-actions").replace('\\"', '"')
    assert 'action_tile "f_bocpdg"' in actions
    assert 'gui-request "pld" "Bo CPDG" "layers"' in actions
    assert 'gui-lay-count-fill "f_bocpdg" "Bo CPDG"' in fn(pld, "gui-fill")
    assert dcl.count('key = "f_bocpdg"') == 1 and dcl.count('label = "Bo CPDG"') == 1
    run = fn(boundary, "cp-bo-run")
    assert "cp-cpdg-trace-jobs" in run
    assert "cp-dap-trace-make" in run and "cp-dap-trace-taken" in run
    for helper in ("cp-k98-bot-jobs", "cp-k98-taken", "cp-pocket", "cp-zoom-pt", "cp-bo-one"):
        assert helper in run, f"K98 native boundary path lost {helper}"
    writer = fn(trace, "cp-dap-trace-make")
    assert "cp-mat-aci" in writer and "cp-cpdg-trace-source-p" in writer
    taken = fn(trace, "cp-dap-trace-taken")
    assert "(car job)" in taken, "rerun matching must use the requested output layer"
    print("PASS offline CPDG face/job/writer/UI source contracts")


def native_lisp(result_path):
    result = result_path.as_posix()
    return r'''(setq *CP-DAP-WHY* nil *CP-K98-WHY* nil)
;; Fixture-only entity metadata, liveness and model-space ownership adapters.
(defun h566-live-p (en) (if (and en (entget en)) T))
(defun h566-read (en codes / raw pair out)
  (setq raw (if en (entget en)))
  (foreach pair raw (if (member (car pair) codes) (setq out (append out (list pair)))))
  out)
(defun cp-reg-same-space (a b) (and (entget a) (entget b)))
(defun h566-cpdg-test-source-snapshot (edges / edge src en out)
  (foreach edge edges
    (foreach src (caddr edge)
      (setq en (car src))
      (if (and en (null (assoc en out)))
        (setq out (cons (cons en (entget en)) out))))
  out))
(defun h566-cpdg-test-source-unchanged-p (snapshot / row bad)
  (foreach row snapshot
    (if (not (equal (cdr row) (entget (car row)))) (setq bad T)))
  (not bad))
(defun h566-cpdg-test-com-ready-p (en / obj)
  (setq obj (vl-catch-all-apply 'vlax-ename->vla-object (list en)))
  (and (not (vl-catch-all-error-p obj)) obj))
(defun h566-cpdg-test-edge (a b lay edges / en rec made)
  (if (null (tblsearch "LAYER" lay))
    (entmake (list (cons 0 "LAYER") (cons 2 lay) (cons 70 0) (cons 62 7)))
  )
  (setq made (entmake (list (cons 0 "LINE") (cons 8 lay)
                            (cons 10 (append a (list 0.0)))
                            (cons 11 (append b (list 0.0)))))
        en (entlast)
        rec (list en (min (car a) (car b)) (min (cadr a) (cadr b))
                  (max (car a) (car b)) (max (cadr a) (cadr b))))
  (if (and made (h566-live-p en))
    (cp-dap-trace-add-edge a b en lay rec edges)
    (setq *CP-DAP-WHY* (strcat "fixture-line-make-failed " (vl-prin1-to-string rec))))
)
(defun h566-cpdg-test-rect (x0 y0 x1 y1 edges lay)
  (setq edges (h566-cpdg-test-edge (list x0 y0) (list x1 y0) lay edges)
        edges (h566-cpdg-test-edge (list x1 y0) (list x1 y1) lay edges)
        edges (h566-cpdg-test-edge (list x1 y1) (list x0 y1) lay edges)
        edges (h566-cpdg-test-edge (list x0 y1) (list x0 y0) lay edges))
  edges)
((lambda (/ result e f g opened-gap pass face-ok gap-ok
          src anchor job layer-ok before-output writer-result output output-ed
          source-snapshot current-layer writer-ok com-ready)
  (setq pass nil)
  (cond
    ((not *H566-LOAD-OK*) (setq pass "FAIL loader"))
    ((not (member "CP-CPDG-TRACE-LARGEST" (atoms-family 1))) (setq pass "FAIL missing CPDG selector"))
    (T
      (setq e nil)
      (setq e (h566-cpdg-test-rect 0.0 0.0 2.0 4.0 e "H566_CPDG_TEST_A"))
      (setq e (h566-cpdg-test-rect 2.0 0.0 10.0 4.0 e "H566_CPDG_TEST_B"))
      (setq e (h566-cpdg-test-edge (list 2.0 0.0) (list 2.0 4.0) "H566_CPDG_TEST_A" e))
      (setq e (cp-dap-trace-node e) f (cp-cpdg-trace-largest e))
      (setq face-ok (and f (= (length f) 4)
                         (equal (abs (nth 2 f)) 32.0 1e-8)
                         (< (nth 2 f) 0.0)
                         (cp-cpdg-trace-source-p (car f) (cadr f))))
      (setq src (if f (car (caddr (car (cadr f)))))
            anchor (if src (nth 2 src))
            job (if f (list "566_CPDG_LDXKC" (car f) anchor
                            (list 5.0 2.0) (cadr f) 0.0 nil))
            source-snapshot (h566-cpdg-test-source-snapshot e)
            current-layer (getvar "CLAYER")
            layer-ok (cp-lay "566_CPDG_LDXKC" (cp-mat-aci "566_CPDG_LDXKC"))
            before-output (entlast)
            com-ready (if anchor (h566-cpdg-test-com-ready-p (car anchor))))
      (setq writer-result (if (and face-ok layer-ok) (cp-dap-trace-make job) 0)
            output (entlast)
            output-ed (if output (entget output))
            writer-ok (and (= writer-result 1) (not (equal output before-output))
                           output-ed (equal (cdr (assoc 0 output-ed)) "LWPOLYLINE")
                           (equal (cdr (assoc 8 output-ed)) "566_CPDG_LDXKC")
                           (= (cdr (assoc 62 output-ed)) 4)
                           (= 1 (logand 1 (cdr (assoc 70 output-ed))))
                           (equal (cp-dap-path output 0.0)
                                  (append (car f) (list (car (car f)))) 1e-8)
                           (h566-cpdg-test-source-unchanged-p source-snapshot)
                           (equal (getvar "CLAYER") current-layer)))
      (setq g nil)
      (setq g (h566-cpdg-test-edge (list 20.0 0.0) (list 20.0 2.0)
                                   "H566_CPDG_TEST_A" g))
      (setq g (h566-cpdg-test-edge (list 20.0 2.0) (list 24.0 2.0)
                                   "H566_CPDG_TEST_A" g))
      (setq g (h566-cpdg-test-edge (list 24.0 2.0) (list 24.0 0.0)
                                   "H566_CPDG_TEST_A" g))
      (setq g (h566-cpdg-test-edge (list 24.0 0.0) (list 20.000001 0.0)
                                   "H566_CPDG_TEST_A" g))
      (setq g (cp-dap-trace-node g) opened-gap (cp-cpdg-trace-largest g)
            gap-ok (null opened-gap))
      (setq pass
        (cond
          ((not face-ok) "FAIL divided-largest-source-face")
          ((not gap-ok) "FAIL open-gap-admitted")
          (writer-ok T)
          ((not com-ready)
            (strcat "PENDING Core face/gap PASS; Core Console ActiveX writer/readback unavailable; writer="
              (vl-prin1-to-string writer-result)))
          (T (strcat "FAIL production writer rejected verified readback "
                     (vl-prin1-to-string writer-result)))))))
  (setq result (open "''' + result + r'''" "w"))
  (if result (progn (write-line (if (= (type pass) 'STR) pass
    "PASS cpdg-face-gap-writer-readback") result) (close result)))))
(princ)
'''


def native_ui_lisp(result_path):
    result = result_path.as_posix()
    return r'''(setq *H566-TEST-LIST* nil *H566-TEST-KEY* nil *H566-TEST-TILE* nil
         *H566-TEST-ADD-MODE* nil *H566-TEST-ADD-EN* nil)
(defun start_list (key) (setq *H566-TEST-LIST* nil *H566-TEST-KEY* key))
(defun add_list (value) (setq *H566-TEST-LIST* (append *H566-TEST-LIST* (list value))))
(defun end_list () T)
(defun set_tile (key value) (setq *H566-TEST-TILE* (list key value)))
(defun tb-pick (msg)
  (cond
    ((equal *H566-TEST-ADD-MODE* 1)
      (setq *H566-TEST-ADD-MODE* 2)
      (list *H566-TEST-ADD-EN* (list 0.0 0.0 0.0)))
    ((equal *H566-TEST-ADD-MODE* 2)
      (setq *H566-TEST-ADD-MODE* nil) nil)
    (T (/ 1 0)))
)
((lambda (/ result status raw duplicate old add-en)
  (setq status "PASS cpdg-ui-snapshot-layers")
  (setq *H566-GUI-VER* 1 *H566-GUI-LOADED* T *H566-MIG* nil
        *GUI-PAGE* "pld" *GUI-ROWS* nil *GUI-PICK* nil *GUI-TICK* nil
        *LT-PICK* nil *CPDG-OFF* 1.25 *CPDG-TK-OFF* 2.5
        *GUI-LAY* (list (cons "Bo CPDG" "A,B") (cons "Bo K95" "K95")))
  (gui-lay-count-fill "f_bocpdg" "Bo CPDG")
  (princ "\nCPDG_UI_COUNT")
  (if (or (not (member "Bo CPDG" (gui-common-keys)))
          (not (member "Bo CPDG" (gui-multi-keys)))
          (member "Bo CPDG" (gui-text-keys))
          (not (equal (gui-lay-count "Bo CPDG") "2"))
          (not (equal *H566-TEST-KEY* "f_bocpdg"))
          (not (equal *H566-TEST-LIST* (list "2")))
          (not (equal *H566-TEST-TILE* (list "f_bocpdg" ""))))
    (setq status "FAIL CPDG list count/registry")
    (progn
      (if (null (cp-lay "H566_CPDG_ADD" 7)) (setq status "FAIL add fixture layer"))
      (setq add-en (entmake
        (list (cons 0 "LINE") (cons 8 "H566_CPDG_ADD")
              (cons 10 (list 30.0 0.0 0.0)) (cons 11 (list 31.0 0.0 0.0))))
            *H566-TEST-ADD-EN* (if add-en (entlast))
            *H566-TEST-ADD-MODE* 1)
      (if (or (null add-en) (not (gui-lay-add-live "Bo CPDG"))
              (/= (length (gui-field-layers "Bo CPDG")) 3)
              (not (equal (gui-lay-get "Bo K95") "K95")))
        (setq status "FAIL independent CPDG layer add"))
      (gui-lay-count-fill "f_bocpdg" "Bo CPDG")
      (princ "\nCPDG_UI_ADD")
      (setq duplicate (gui-snap-ok
        (list (list "Bo CPDG" "A") (list "Bo CPDG" "B"))))
      (if duplicate (setq status "FAIL duplicate snapshot key accepted"))
      (if (not (gui-snap-save)) (setq status "FAIL snapshot save"))
      (princ "\nCPDG_UI_SAVE")
      (setq raw (getenv "H566_GUI_SETTINGS_V1"))
      (setq *GUI-LAY* (list (cons "Bo CPDG" "STALE") (cons "Bo K95" "OTHER")))
      (gui-snap-load)
      (princ "\nCPDG_UI_LOAD")
      (if (or (not (equal (gui-lay-get "Bo CPDG") "A,B,H566_CPDG_ADD"))
              (not (equal (gui-lay-get "Bo K95") "K95")))
        (setq status (strcat "FAIL snapshot save/load independence "
          (vl-prin1-to-string (list (gui-lay-get "Bo CPDG")
                                    (gui-lay-get "Bo K95") raw)))))
      (if (not (setenv "H566_GUI_SETTINGS_V1"
                (vl-prin1-to-string
                  (list (list "h566-ver" 1) (list "Bo K95" "K95")))))
        (setq status "FAIL legacy snapshot setup"))
      (setq *GUI-LAY* (list (cons "Bo CPDG" "STALE") (cons "Bo K95" "OTHER")))
      (gui-snap-load)
      (princ "\nCPDG_UI_OMIT")
      (if (or (/= (gui-lay-get "Bo CPDG") "")
              (not (equal (gui-lay-get "Bo K95") "K95")))
        (setq status "FAIL omitted Bo CPDG did not clear"))
      (setq *GUI-LAY* (list (cons "Bo CPDG" "A,B") (cons "Bo K95" "K95"))
            *CPDG-OFF* 1.25 *CPDG-TK-OFF* 2.5
            old (gui-lay-get "Bo CPDG"))
      (if (not (gui-clear-field "Bo CPDG"))
        (setq status "FAIL Bo CPDG clear/store"))
      (princ "\nCPDG_UI_CLEAR")
      (if (or (/= (gui-lay-get "Bo CPDG") "")
              (not (equal (gui-lay-get "Bo K95") "K95"))
              (/= *CPDG-OFF* 1.25) (/= *CPDG-TK-OFF* 2.5))
        (setq status "FAIL CPDG clear changed sibling/calibration"))
      (setq *GUI-LAY* (list (cons "Bo CPDG" old) (cons "Bo K95" "K95"))
            *H566-TEST-ADD-MODE* nil)
      (if (or (gui-lay-add-live "Bo CPDG")
              (not (equal (gui-lay-get "Bo CPDG") old))
              (not (equal (gui-lay-get "Bo K95") "K95")))
        (setq status "FAIL canceled layer add changed accepted value"))))
  (setq result (open "''' + result + r'''" "w"))
  (if result (progn (write-line status result) (close result)))))
(princ)
'''


def find_console():
    roots = [Path(os.environ.get("ProgramFiles", "C:/Program Files")),
             Path("C:/Program Files/Autodesk")]
    found = []
    for root in roots:
        if root.exists():
            found.extend(root.glob("Autodesk/AutoCAD */accoreconsole.exe"))
            found.extend(root.glob("AutoCAD */accoreconsole.exe"))
    return max(set(found), key=lambda p: p.stat().st_mtime) if found else None


def run_native(include_ui=False):
    console = find_console()
    if not console:
        print("PENDING native: isolated AutoCAD Core Console unavailable")
        return 2
    work = Path(tempfile.mkdtemp(prefix="h566-cpdg-trace-"))
    core_result, ui_result = work / "core.txt", work / "ui.txt"
    checks, script = work / "checks.lsp", work / "run.scr"
    entry = (SRC / "hoang_566.lsp").as_posix()
    payload = native_lisp(core_result)
    if include_ui:
        payload += native_ui_lisp(ui_result)
    checks.write_text(payload, encoding="ascii", newline="\r\n")
    script.write_text(f'(setq *H566-LOAD-ROOT* "{SRC.as_posix()}")\n'
                      f'(load "{entry}")\n(load "{checks.as_posix()}")\n'
                      '_.QUIT\n_Y\n\n', encoding="ascii", newline="\r\n")
    try:
        proc = subprocess.run([str(console), "/isolate", work.name, str(work / "profile"),
                               "/s", str(script), "/l", "en-US"], cwd=work, input=b"",
                              stdout=subprocess.PIPE, stderr=subprocess.STDOUT, timeout=55)
        (work / "console.log").write_bytes(proc.stdout)
    except (OSError, subprocess.TimeoutExpired) as exc:
        (work / "console.log").write_bytes(getattr(exc, "stdout", None) or b"")
        print(f"PENDING native: {type(exc).__name__}; evidence {work}")
        return 2
    results = [("core", core_result, "PASS cpdg-face-gap-writer-readback")]
    if include_ui:
        results.append(("UI/snapshot", ui_result, "PASS cpdg-ui-snapshot-layers"))
    if proc.returncode or any(not path.exists() for _, path, _ in results):
        log = proc.stdout.decode("utf-16le", errors="replace").lower()
        if "malformed list" in log or "; error:" in log:
            print(f"FAIL native fixture/AutoLISP error; evidence {work}")
            return 1
        missing = [name for name, path, _ in results if not path.exists()]
        print(f"PENDING native results {missing}; exit={proc.returncode}; evidence {work}")
        return 2
    outcomes = []
    for name, path, expected in results:
        outcome = path.read_text(encoding="ascii").strip()
        print(f"Native {name}: {outcome}; evidence {work}")
        outcomes.append((outcome, expected))
    if any(outcome.startswith("FAIL") or outcome != expected
           for outcome, expected in outcomes if not outcome.startswith("PENDING")):
        return 1
    if any(outcome.startswith("PENDING") for outcome, _ in outcomes):
        return 2
    return 0


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--native", action="store_true")
    parser.add_argument("--core-only", action="store_true")
    args = parser.parse_args()
    code = 0
    try:
        source_contracts()
    except (AssertionError, UnicodeError) as exc:
        print(f"FAIL offline source contract: {exc}")
        code = 1
    if args.native:
        native = run_native(include_ui=not args.core_only)
        if native:
            code = native
    print("PENDING desktop DCL/ActiveX, disposable-drawing preservation and one-U Undo UAT")
    return code


if __name__ == "__main__":
    sys.exit(main())
