#!/usr/bin/env python3
"""Natural-ground wiring/format contracts and opt-in isolated AutoLISP demo.

No desktop attachment, input DWG, saves, trust changes or Python geometry port.
Native exit 2 is PENDING, not PASS. Desktop DCL/EXTEND/Undo require separate UAT.
"""
import argparse
import os
import re
import subprocess
import sys
import tempfile
from pathlib import Path

sys.dont_write_bytecode = True
sys.path.insert(0, str(Path(__file__).resolve().parent))
from check_drawing_inputs import SRC, balanced, check_manifest_and_command, form_text, load
from check_legacy_source import TOKENS

LABEL = r"\U+0110\U+01B0\U+1EDDng t\U+1EF1 nhi\U+00EAn"
FILES = ("hoang_566.dcl", "screens/pld.lsp", "screens/main.lsp",
         "inputs/layers.lsp", "screens/snapshot.lsp", "functions/k98-side.lsp",
         "actions/bienk98.lsp")


def source_contracts():
    texts = {rel: load(SRC / rel) for rel in FILES}
    ground = texts["functions/k98-side.lsp"]
    for name in ("kb-ground-records", "kb-ground-y", "kb-ground-read",
                 "kb-side-ground-check", "kb-ground-demo"):
        form_text(ground, name)
    for rel, text in texts.items():
        dcl = rel.endswith("dcl")
        assert balanced(text, "{" if dcl else "(", "}" if dcl else ")",
                        ("//",) if dcl else (";",)), rel
        if not dcl:
            assert all(m.group().isascii() for m in TOKENS.finditer(text)
                       if m.group().startswith('"')), f"nonportable literal: {rel}"
    keys = load(SRC / "inputs/keys.lsp")
    assert LABEL in form_text(keys, "gui-common-keys")
    for name in ("gui-multi-keys", "gui-text-keys"):
        assert LABEL not in form_text(keys, name), name
    pld = texts["screens/pld.lsp"]
    actions = form_text(pld, "gui-actions")
    for tile, request in (("f_duongtunhien", "pick"), ("c_duongtunhien", "field-clear")):
        assert texts["hoang_566.dcl"].count(f'key = "{tile}"') == 1, tile
        assert f'(action_tile "{tile}" "(gui-request \\"pld\\" \\"{LABEL}\\" \\"{request}\\")")' in actions, tile
    assert texts["hoang_566.dcl"].count('key = "v_duongtunhien"') == 1
    assert f'(set_tile "v_duongtunhien" (gui-lay-get "{LABEL}"))' in form_text(pld, "gui-fill")
    for rel, name in (("screens/main.lsp", "c:H566"), ("inputs/layers.lsp", "gui-clear-field"),
                      ("screens/snapshot.lsp", "gui-snap-ok"), ("screens/snapshot.lsp", "gui-snap-save")):
        assert LABEL in form_text(texts[rel], name), name
    run = form_text(texts["actions/bienk98.lsp"], "kb-extend-run")
    gather = run.index("'kb-ground-records")
    gate = run.index("'kb-side-ground-check")
    assert run.index('(= side-mode "sides")') < gather < gate
    assert gate < run.index("(setq specs (append specs (list pr)))") < run.index('(setq prior (entlast)')
    assert '(and (equal (car ground-check) "ok") (cadr ground-check))' in run
    assert '(cp-cmd (append (list "_.EXTEND" "") todo (list "")))' in run
    assert "(kb-out-sides items cens *CPDG-RAD* rrows)" in run
    assert "(kb-bottom-k95-parts" in run
    assert ground.count("(kb-ground-demo)") == 0, "demo must not run at load time"
    check_manifest_and_command()
    print("PASS offline natural-ground wiring, source format and public-command contracts")


def run_native():
    consoles = sorted(Path(os.environ.get("ProgramFiles", "C:/Program Files")).glob(
        "Autodesk/AutoCAD */accoreconsole.exe"))
    if not consoles:
        print("PENDING native: Core Console unavailable")
        return 2
    work = Path(tempfile.mkdtemp(prefix="h566-ground-check-"))
    result = work / "result.txt"
    checks = work / "checks.lsp"
    checks.write_text(
        '(setq outcome (if (and *H566-LOAD-OK* (member "KB-GROUND-DEMO" (atoms-family 1)))\n'
        "  (vl-catch-all-apply 'kb-ground-demo nil) nil))\n"
        '(setq f (open test-result "w"))\n'
        '(write-line (if (eq outcome T) "PASS kb-ground-demo"\n'
        '  (strcat "FAIL kb-ground-demo " (vl-prin1-to-string outcome))) f)\n(close f)\n',
        encoding="ascii")
    script = work / "run.scr"
    script.write_text(f'(setq *H566-LOAD-ROOT* "{SRC.as_posix()}")\n'
                      f'(load "{(SRC / "hoang_566.lsp").as_posix()}")\n'
                      f'(setq test-result "{result.as_posix()}")\n(load "{checks.as_posix()}")\n'
                      '_.QUIT\n_Y\n\n', encoding="ascii")
    try:
        proc = subprocess.run([str(consoles[-1]), "/isolate", work.name, str(work / "profile"),
                               "/s", str(script), "/l", "en-US"], cwd=work, input=b"",
                              stdout=subprocess.PIPE, stderr=subprocess.STDOUT, timeout=60)
        (work / "console.log").write_bytes(proc.stdout)
    except (OSError, subprocess.TimeoutExpired) as exc:
        (work / "console.log").write_bytes(getattr(exc, "stdout", None) or b"")
        print(f"PENDING native: {type(exc).__name__}; evidence {work}")
        return 2
    if proc.returncode or not result.exists():
        print(f"PENDING native: exit={proc.returncode}, result={result.exists()}; evidence {work}")
        return 2
    outcome = result.read_text(encoding="ascii").strip()
    print(f"Native production AutoLISP: {outcome}; evidence {work}")
    return 0 if outcome == "PASS kb-ground-demo" else 1


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--native", action="store_true")
    args = parser.parse_args()
    code = run_native() if args.native else 0
    try:
        source_contracts()
    except AssertionError as exc:
        print(f"FAIL offline: {exc}")
        code = 1
    print("PENDING desktop DCL / real EXTEND / source preservation / one-U Undo UAT")
    return code


if __name__ == "__main__":
    sys.exit(main())
