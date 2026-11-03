#!/usr/bin/env python3
"""Finish-line source contracts plus opt-in production AutoLISP/Core Console checks.

No Python geometry port. Native checks use an isolated, unsaved disposable drawing;
DCL interaction, desktop ActiveX color normalization and operation Undo remain UAT.
Exit 2 means native PENDING, never PASS. No security settings are changed.
"""

import argparse
import os
import re
import subprocess
import sys
import tempfile
from pathlib import Path

sys.dont_write_bytecode = True
from check_drawing_inputs import (ROOT, SRC, balanced, check_manifest_and_command,
                                  form_text, load, norm)
from check_legacy_source import TOKENS

LABEL = r"\U+0110\U+01B0\U+1EDDng ho\U+00E0n thi\U+1EC7n"
EXISTING_LABEL = r"\U+0110\U+01B0\U+1EDDng hi\U+1EC7n tr\U+1EA1ng"
RUNTIME = ("functions/trim-repair.lsp", "functions/lowline-run.lsp",
           "actions/danhcap.lsp", "inputs/keys.lsp", "screens/pld.lsp", "hoang_566.dcl")

# Only callback recording is substituted, as in check_legacy_source. Geometry,
# writers, layer-list and snapshot functions below are the actual loaded source.
ENGINE = r'''
(defun source-check (name ok)
  (setq checks (1+ checks))
  (if (not ok) (setq failures (cons name failures))))
(defun finish-paths (items mode / *tb-clockwise*)
  (setq *tb-clockwise* mode)
  (tb-low-paths items 0.05))
(defun finish-best (cands dir mode / *tb-clockwise*)
  (setq *tb-clockwise* mode)
  (tb-best cands dir 0.05))
(defun finish-error (/ *tb-clockwise*)
  (setq *tb-clockwise* T)
  (/ 1 0))
(defun finish-ray (id p) (list id id '(0.0 0.0 0.0) p 'source))
(setq checks 0 failures nil)
(source-check "entry-loaded" *H566-LOAD-OK*)
(source-check "low-demo-before" (eq T (tb-low-demo)))
(setq fixture '((lead ((0.0 0.0 0.0) (2.0 0.0 0.0)))
                (upper ((2.0 0.0 0.0) (3.0 1.0 0.0) (4.0 0.0 0.0)))
                (lower ((2.0 0.0 0.0) (3.0 -1.0 0.0) (4.0 0.0 0.0)))))
(setq upper '((0.0 0.0 0.0) (2.0 0.0 0.0) (3.0 1.0 0.0) (4.0 0.0 0.0))
      lower '((0.0 0.0 0.0) (2.0 0.0 0.0) (3.0 -1.0 0.0) (4.0 0.0 0.0)))
(foreach mode '(nil T)
  (foreach rev '(nil T)
    (setq items (if rev (mapcar '(lambda (it) (list (car it) (reverse (cadr it)))) fixture) fixture))
    (setq paths (finish-paths items mode))
    (source-check (strcat (if mode "cw-upper" "ccw-lower") (if rev "-reversed" ""))
      (and (= 1 (length paths)) (equal (caar paths) (if mode upper lower) 1e-6)))))
(setq east (finish-ray 0 '(1.0 0.0 0.0)) west (finish-ray 1 '(-1.0 0.0 0.0)))
(source-check "cw-reverse-north-origin" (= 1 (car (finish-best (list east west) '(0.0 1.0) T))))
(source-check "ccw-reverse-north-origin" (= 0 (car (finish-best (list east west) '(0.0 1.0) nil))))
(setq up (finish-ray 2 '(1.0 0.01 0.0)) down (finish-ray 3 '(1.0 -0.01 0.0)))
(source-check "cw-zero-wrap" (= 3 (car (finish-best (list up down) '(-1.0 0.0) T))))
(source-check "ccw-zero-wrap" (= 2 (car (finish-best (list down up) '(-1.0 0.0) nil))))
(foreach mode '(nil T)
  (source-check "equal-angle-tie" (= 0 (car (finish-best (list (finish-ray 4 '(2.0 0.0 0.0)) east) '(1.0 0.0) mode))))
  (foreach pair '((((-10.0 0.0 0.0) (0.0 0.0 0.0)) ((5.0 0.0 0.0) (15.0 0.0 0.0)))
                  (((0.0 0.0 0.0) (2.0 2.0 0.0)) ((0.0 1.0 0.0) (1.0 2.0 0.0))))
    (setq paths (finish-paths (list (list 'a (car pair)) (list 'b (cadr pair))) mode))
    (source-check "disconnected-no-bridge" (and (= 2 (length paths))
      (vl-every '(lambda (path) (or (equal (car path) (car pair) 1e-6)
                                  (equal (car path) (cadr pair) 1e-6))) paths)))))
(setq raw '(((0.0 0.0 0.0) (1.0 0.0 0.0) a) ((1.0 0.0 0.0) (2.0 0.0 0.0) b)))
(source-check "direct-edge" (tb-end-link-p raw '(0.0 0.0 0.0) '(1.0 0.0 0.0) 1e-6))
(source-check "direct-edge-reversed" (tb-end-link-p raw '(1.0 0.0 0.0) '(0.0 0.0 0.0) 1e-6))
(source-check "not-near-edge" (not (tb-end-link-p raw '(0.0 0.0 0.0) '(1.0 0.0001 0.0) 1e-6)))
(source-check "not-indirect-edge" (not (tb-end-link-p raw '(0.0 0.0 0.0) '(2.0 0.0 0.0) 1e-6)))
(setq flag-before *tb-clockwise*)
(source-check "caught-mode-error" (vl-catch-all-error-p (vl-catch-all-apply 'finish-error nil)))
(source-check "mode-restored" (equal flag-before *tb-clockwise*))
(source-check "low-demo-after" (eq T (tb-low-demo)))
(source-check "writer-entry" (member "TB-PATH-POLY" (atoms-family 1)))
(if (member "TB-PATH-POLY" (atoms-family 1))
  (progn
    (setq clay (getvar "CLAYER"))
    (entmake '((0 . "LINE") (8 . "0") (62 . 5) (420 . 255) (10 0.0 0.0 0.0) (11 4.0 0.0 0.0)))
    (setq src (entlast) before (entget src) prior (entlast))
    (source-check "invalid-no-layer-or-entity" (and
      (null (tb-path-poly before '((0.0 0.0 0.0)) 256 "H566_invalid_finish_check"))
      (equal prior (entlast)) (null (tblsearch "LAYER" "H566_invalid_finish_check"))))
    ;; Native ACI/readback here is not desktop h566-fixed-layer COM acceptance.
    (foreach spec '(("H566_duonghoanthien" 1) ("H566_duonghientrang" 3))
      (cp-lay (car spec) (cadr spec))
      (setq pts (caar (finish-paths fixture (= 1 (cadr spec)))))
      (source-check "writer-created" (tb-path-poly (cons '(38 . 2.5) before) pts 256 (car spec)))
      (setq ed (entget (entlast)) verts nil)
      (foreach pair ed (if (= 10 (car pair)) (setq verts (append verts (list (cdr pair))))))
      (source-check "writer-readback" (and (= "LWPOLYLINE" (cdr (assoc 0 ed)))
        ;; AutoCAD omits DXF 62 when the entity uses the default ByLayer color.
        (= (car spec) (cdr (assoc 8 ed))) (member (cdr (assoc 62 ed)) '(nil 256))
        (null (assoc 420 ed)) (= 0 (cdr (assoc 70 ed))) (= 2.5 (cdr (assoc 38 ed)))
        (equal verts (mapcar '(lambda (p) (list (car p) (cadr p))) pts) 1e-6)
        (= (cadr spec) (cdr (assoc 62 (tblsearch "LAYER" (car spec))))))))
    (source-check "red-wrapper" (tb-red-poly before lower 256))
    (source-check "red-wrapper-layer" (= "H566_duonghientrang" (cdr (assoc 8 (entget (entlast))))))
    (source-check "sources-and-clayer-unchanged" (and (equal before (entget src)) (= clay (getvar "CLAYER"))))))
'''

GUI = r'''
(defun action_tile (key value) (setq callbacks (cons (cons key value) callbacks)))
(defun done_dialog (code) code)
(setq callbacks nil finish-label "\U+0110\U+01B0\U+1EDDng ho\U+00E0n thi\U+1EC7n")
(gui-actions)
(foreach spec (list (list "f_duonghoanthien" finish-label "layers")
                    (list "op_duonghoanthien" "duonghoanthien" "op")
                    (list "f_noinet" (tb-noi-lab) "layers")
                    (list "op_danhcap" "danhcap" "op"))
  (eval (read (cdr (assoc (car spec) callbacks))))
  (source-check "literal-callback" (equal *GUI-REQ* (list "pld" (cadr spec) (caddr spec)))))
(setq *GUI-LAY* nil *GUI-ROWS* nil *H566-MIG* nil *H566-GUI-VER* 1 *GUI-PAGE* "pld")
(gui-lay-add finish-label "FIN_A,FIN_B,fin_a")
(gui-lay-add (tb-noi-lab) "LOW_A")
(source-check "independent-multilayer-dedup-count" (and (= "2" (gui-lay-count finish-label))
  (= "1" (gui-lay-count (tb-noi-lab))) (= "FIN_A,FIN_B" (gui-lay-get finish-label))))
(source-check "snapshot-save" (gui-snap-save))
(setq *GUI-LAY* nil)
(gui-snap-load)
(source-check "snapshot-roundtrip" (and (= "FIN_A,FIN_B" (gui-lay-get finish-label))
  (= "LOW_A" (gui-lay-get (tb-noi-lab)))))
(source-check "clear-finish" (gui-clear-field finish-label))
(gui-snap-load)
(source-check "clear-independent" (and (= "" (gui-lay-get finish-label))
  (= "LOW_A" (gui-lay-get (tb-noi-lab)))))
(gui-lay-add finish-label "STALE")
(setenv "H566_GUI_SETTINGS_V1" (vl-prin1-to-string (list '("h566-ver" 1) (list (tb-noi-lab) "LOW_B"))))
(gui-snap-load)
(source-check "old-snapshot-clears-new-field" (and (= "" (gui-lay-get finish-label))
  (= "LOW_B" (gui-lay-get (tb-noi-lab)))))
(setq old-label "N\U+1ED1i n\U+00E9t th\U+1EA5p"
      existing-label "\U+0110\U+01B0\U+1EDDng hi\U+1EC7n tr\U+1EA1ng")
(source-check "canonical-existing-key" (and (equal (tb-noi-lab) existing-label)
  (member existing-label (gui-common-keys)) (member existing-label (gui-multi-keys))
  (not (member old-label (gui-common-keys)))))
(setq alias-settings (list '("h566-ver" 1) (list old-label "OLD_A,OLD_B")
  (list finish-label "KEEP_FIN") '("K98" "KEEP_K98")
  '("L\U+00FD tr\U+00ECnh" "STATION") '("D\U+00F3ng TK" "GUIDE") '("Text TK" "TEXT")
  '("cpg-rad" 2.5) '("cpg-off" 3.25) '("cpg-tk-off" 4.5)
  '("lt-kl" ("QTY")) '("page" "kl")))
(setenv "H566_GUI_SETTINGS_V1" (vl-prin1-to-string alias-settings))
(gui-snap-load)
(source-check "legacy-snapshot-migrates-and-preserves-settings" (and
  (= "OLD_A,OLD_B" (gui-lay-get existing-label)) (not (assoc old-label *GUI-LAY*))
  (= "KEEP_FIN" (gui-lay-get finish-label)) (= "KEEP_K98" (gui-lay-get "K98"))
  (= "TEXT" (gui-lay-get "Text TK")) (equal *LT-TEXT* '("STATION"))
  (equal *LT-DONG* '("GUIDE")) (= *CPDG-RAD* 2.5) (= *LT-RAD* 2.5)
  (= *CPDG-OFF* 3.25) (= *CPDG-TK-OFF* 4.5)
  (equal *LT-KL* '("QTY")) (= *GUI-PAGE* "kl") (= *H566-GUI-VER* 1)))
(setenv "H566_GUI_SETTINGS_V1" (vl-prin1-to-string (list '("h566-ver" 1) (list old-label nil))))
(gui-snap-load)
(source-check "legacy-nil-snapshot-migrates" (and (assoc existing-label *GUI-LAY*)
  (null (cdr (assoc existing-label *GUI-LAY*))) (not (assoc old-label *GUI-LAY*))))
(foreach bad '(42 "" ("NOT_A_STRING") (progn (setq must-not-eval T)))
  (source-check "malformed-legacy-alias-rejected"
    (not (gui-snap-ok (list '("h566-ver" 1) (list old-label bad))))))
(source-check "duplicate-legacy-alias-rejected" (not (gui-snap-ok
  (list '("h566-ver" 1) (list old-label "A") (list old-label "B")))))
(foreach value '(nil "CANON_A,CANON_B")
  (foreach rev '(nil T)
    (setq pairs (list (list old-label "OLD") (list existing-label value)))
    (setenv "H566_GUI_SETTINGS_V1" (vl-prin1-to-string
      (cons '("h566-ver" 1) (if rev (reverse pairs) pairs))))
    (gui-snap-load)
    (source-check (strcat "canonical-" (if value "value" "clear") (if rev "-first" "-last"))
      (and (assoc existing-label *GUI-LAY*) (equal value (cdr (assoc existing-label *GUI-LAY*)))
           (not (assoc old-label *GUI-LAY*))))))
(setq *GUI-LAY* (list (cons old-label "LIVE_A,live_a,LIVE_B")
  (cons finish-label "LIVE_FIN") '("K98" . "LIVE_K98")))
(gui-seed)
(source-check "live-alias-migrates" (and (= "LIVE_A,LIVE_B" (gui-lay-get existing-label))
  (not (assoc old-label *GUI-LAY*)) (= "LIVE_FIN" (gui-lay-get finish-label))
  (= "LIVE_K98" (gui-lay-get "K98"))))
'''


def source_contracts(engine_only):
    texts = {rel: load(SRC / rel) for rel in RUNTIME}
    for rel, text in texts.items():
        assert balanced(text, "{" if rel.endswith("dcl") else "(",
                        "}" if rel.endswith("dcl") else ")",
                        ("//",) if rel.endswith("dcl") else (";",)), rel
        if rel.endswith("lsp"):
            assert all(m.group().isascii() for m in TOKENS.finditer(text)
                       if m.group().startswith('"')), f"nonportable literal: {rel}"
    repair, low, action, keys, pld, dcl = (texts[rel] for rel in RUNTIME)
    best = form_text(repair, "tb-best")
    assert "(setq back (angle dir '(0.0 0.0)))" in best
    assert "*tb-clockwise*" in best, "missing clockwise sweep in production tb-best"
    for name, args in (("tb-best", "cands dir tol"), ("tb-walk", "reps edges comp start tol")):
        assert f"(defun {name} ({args} /" in norm(repair)
    writer = form_text(low, "tb-path-poly")
    assert writer.index("(< (length pts) 2)") < writer.index("tb-h566-lay")
    assert '(cons 62 col)' in writer and '(cons 70 0)' in writer and '(cons 8 lay)' in writer
    assert '(assoc 38 ed)' in writer and '420' not in writer
    assert '(tb-path-poly ed pts col "H566_duonghientrang")' in form_text(low, "tb-red-poly")
    run = form_text(action, "tb-trace-run")
    for token in (LABEL, '"H566_duonghoanthien" 1', '"H566_duonghientrang" 3',
                  '*tb-clockwise*', '(gui-lay-get lab)', '(gui-lay-put lab',
                  "'tb-low-paths (list items fuzz)", '(tb-path-poly ed (car path) 256 outlay)',
                  '(h566-fixed-layer outlay aci)', '(gui-zone-has e)', '(cp-source-visible-p e)',
                  '(cp-k98-in-circles ed cens *CPDG-RAD*)', '(cp-reg-cens',
                  '(cp-undo-ready (getvar "UNDOCTL"))', '(cp-undo-close uopen',
                  '(tblobjname "LAYER" outlay)', '(entget lrec)', '(entlast)', '(not (equal',
                  '(= 8 (logand (getvar "UNDOCTL") 8))'):
        assert token in run, f"shared run lost {token}"
    assert '(tb-trace-run nil)' in form_text(action, "h566-op-danhcap")
    assert '(tb-trace-run T)' in form_text(action, "h566-op-duonghoanthien")
    assert not re.search(r'\((?:entdel|entmod|vla-put-\S+)\b|\(setvar "CLAYER"|"_\.(?:U|SAVE|QSAVE|OPEN)"', run, re.I)
    check_manifest_and_command()
    if not engine_only:
        for name in ('gui-common-keys', 'gui-multi-keys'):
            assert f'"{LABEL}"' in form_text(keys, name)
        for key in ('f_duonghoanthien', 'op_duonghoanthien'):
            assert dcl.count(f'key = "{key}"') == 1
            assert f'action_tile "{key}"' in pld
        assert dcl.count('label = "Đường hoàn thiện"') == 2
        assert dcl.count('label = "Đường hiện trạng"') == 2
        assert f'(defun tb-noi-lab () "{EXISTING_LABEL}")' in load(SRC / 'screens/main.lsp')
        assert '(gui-lay-count-fill "f_noinet" (tb-noi-lab))' in norm(pld)
        assert f'(gui-lay-count-fill "f_duonghoanthien" "{LABEL}")' in norm(pld)
        dispatch = form_text(pld, 'gui-op')
        assert dispatch.count('"duonghoanthien"') == 2
        assert '(h566-op-duonghoanthien)' in dispatch
        assert dispatch.index('(gui-capture p1 p2 nil)') < dispatch.index('(setq *GUI-FROM* T)') < dispatch.index('(h566-op-duonghoanthien)')
        for rel, name, token in (("screens/main.lsp", "c:H566", '(gui-lay-loop req)'),
                                 ("screens/layers.lsp", "gui-lay-loop", '(gui-multi-keys)'),
                                 ("screens/snapshot.lsp", "gui-snap-save", '(gui-common-keys)'),
                                 ("screens/snapshot.lsp", "gui-snap-load", '(gui-common-keys)')):
            assert token in form_text(load(SRC / rel), name)
    print('PASS offline source/format contracts (not native geometry or desktop UAT)')


def run_native(engine_only):
    consoles = sorted(Path(os.environ.get('ProgramFiles', 'C:/Program Files')).glob('Autodesk/AutoCAD */accoreconsole.exe'))
    if not consoles:
        print('PENDING native: Core Console unavailable')
        return 2
    work = Path(tempfile.mkdtemp(prefix='h566-finish-check-'))
    result = work / 'result.txt'
    checks = work / 'checks.lsp'
    checks.write_text(ENGINE + ('' if engine_only else GUI) +
                      '\n(setq f (open test-result "w"))\n'
                      '(write-line (if failures (strcat "FAIL " (vl-prin1-to-string (reverse failures))) '
                      '(strcat "PASS " (itoa checks))) f)\n(close f)\n(princ)\n', encoding='ascii')
    script = work / 'run.scr'
    script.write_text(f'(setq *H566-LOAD-ROOT* "{SRC.as_posix()}")\n'
                      f'(load "{(SRC / "hoang_566.lsp").as_posix()}")\n'
                      f'(setq test-result "{result.as_posix()}")\n(load "{checks.as_posix()}")\n'
                      '_.QUIT\n_Y\n\n', encoding='ascii')
    try:
        proc = subprocess.run([str(consoles[-1]), '/isolate', work.name, str(work / 'profile'),
                               '/s', str(script), '/l', 'en-US'], cwd=work, input=b'',
                              stdout=subprocess.PIPE, stderr=subprocess.STDOUT, timeout=90)
        (work / 'console.log').write_bytes(proc.stdout)
    except (OSError, subprocess.TimeoutExpired) as exc:
        (work / 'console.log').write_bytes(getattr(exc, 'stdout', None) or b'')
        print(f'PENDING native: {type(exc).__name__}; evidence {work}')
        return 2
    if proc.returncode or not result.exists():
        print(f'PENDING native: console exit={proc.returncode}, result={result.exists()}; evidence {work}')
        return 2
    outcome = result.read_text(encoding='ascii').strip()
    print(f'Native production LISP: {outcome}; evidence {work}')
    if outcome.startswith('FAIL '):
        return 1
    return 0 if re.fullmatch(r'PASS [1-9][0-9]*', outcome) else 2


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--engine-only', action='store_true')
    parser.add_argument('--native', action='store_true')
    args = parser.parse_args()
    # Native runs first so the pre-implementation RED actually tests CW geometry.
    code = run_native(args.engine_only) if args.native else 0
    try:
        source_contracts(args.engine_only)
    except AssertionError as exc:
        print(f'FAIL offline: {exc}')
        code = 1
    print('PENDING desktop DCL / ActiveX stale-TrueColor normalization / whole-operation Undo UAT')
    return code


if __name__ == '__main__':
    sys.exit(main())
