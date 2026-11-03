#!/usr/bin/env python3
"""Offline source-contract checks for quick 261101-lf2.

These checks read source text only. They do NOT execute AutoLISP and are NOT
AutoCAD or drawing acceptance evidence.
"""

import argparse
import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
SRC = ROOT / "src"
BOM = b"\xef\xbb\xbf"

RETIRED_INPUTS = ("Taluy", "Đáy đắp")
RETIRED_KEYS = ("f_taluy", "f_daydap")
RETAINED_KEYS = ("f_noinet", "f_k98", "f_bok95")
RETAINED_BUTTONS = (
    "op_bienk98", "op_morongbienk98", "op_danhcap", "op_bok98",
    "op_bolopdap", "op_cpdg", "op_dongtk",
)
ROLE_HELPERS = ("cp-dap-trace-fill-side", "cp-dap-trace-taluy-p")
LEGACY_27 = (
    # dap-jobs.lsp
    "cp-dap-items", "cp-dap-bottom-recs", "cp-dap-hit", "cp-dap-bottom-hit",
    "cp-dap-jobs", "cp-dap-pt", "cp-dap-audit-xyz", "cp-dap-audit-result",
    "cp-dap-audit-end",
    # boundary-records.lsp
    "cp-dap-span", "cp-dap-covers", "cp-dap-valid", "cp-dap-accept",
    "cp-dap-taken",
    # dap-audit.lsp
    "cp-dap-fail", "cp-dap-gap", "cp-dap-face", "cp-dap-audit",
    "cp-dap-geom-path", "cp-dap-geom-id", "cp-dap-geom-print",
    "cp-dap-set-file", "cp-dap-set-view", "cp-dap-set-lines",
    "cp-dap-set-print", "cp-dap-same-xy", "cp-dap-view-box",
)
SHARED_JOBS = (
    "cp-dap-owner-p", "cp-dap-point-p", "cp-dap-tag", "cp-seg-pairs",
    "cp-ray-at", "cp-item-dist", "cp-pocket", "cp-dap-audit-points",
)
SHARED_RECORDS = (
    "cp-dap-path", "cp-fix-demo", "cp-out-here", "cp-out-at",
    "cp-k98-taken", "cp-out-recs", "cp-out-buckets", "cp-wall-drop",
    "cp-wall-items", "cp-grp-at", "cp-hit-lays", "cp-source-demo",
)

DCL = SRC / "hoang_566.dcl"
KEYS = SRC / "inputs" / "keys.lsp"
PLD = SRC / "screens" / "pld.lsp"
SNAP = SRC / "screens" / "snapshot.lsp"
TRACE = SRC / "functions" / "dap-trace.lsp"
TOPO = SRC / "functions" / "dap-topology.lsp"
K98 = SRC / "functions" / "k98-layers.lsp"
BOUNDARY = SRC / "actions" / "boundary.lsp"
JOBS = SRC / "functions" / "dap-jobs.lsp"
AUDIT = SRC / "functions" / "dap-audit.lsp"
RECORDS = SRC / "functions" / "boundary-records.lsp"


def norm(text):
    return re.sub(r"\s+", " ", text)


def load(path):
    data = path.read_bytes()
    assert data.startswith(BOM), f"{path}: missing UTF-8 BOM"
    assert data.count(BOM) == 1, f"{path}: expected exactly one BOM"
    assert data.count(b"\n") == data.count(b"\r\n") == data.count(b"\r"), \
        f"{path}: newlines are not CRLF-only"
    return data.decode("utf-8-sig")


def balanced(text, opener, closer, line_comments):
    depth = 0
    i = 0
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
        elif any(text.startswith(c, i) for c in line_comments):
            end = text.find("\n", i)
            i = len(text) if end < 0 else end
            continue
        elif ch == opener:
            depth += 1
        elif ch == closer:
            depth -= 1
            if depth < 0:
                return False
        i += 1
    return depth == 0


def form_at(text, start):
    depth = 0
    i = start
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
    raise AssertionError("unbalanced form")


def form_text(text, name):
    match = re.search(r"\(defun\s+" + re.escape(name) + r"(?=[\s()])", text, re.I)
    assert match, f"definition {name} missing"
    return norm(form_at(text, match.start()))


def has(text, name):
    return re.search(r"(?<![A-Za-z0-9_-])" + re.escape(name) + r"(?![A-Za-z0-9_-])", text, re.I)


def has_def(text, name):
    return re.search(r"\(defun\s+" + re.escape(name) + r"(?=[\s()])", text, re.I)


def check_encoding_and_balance():
    files = sorted(list(SRC.rglob("*.lsp")) + list(SRC.rglob("*.dcl")))
    assert files, "no src LSP/DCL files"
    for path in files:
        text = load(path)
        if path.suffix == ".lsp":
            assert balanced(text, "(", ")", (";",)), f"{path}: unbalanced LSP forms"
        else:
            assert balanced(text, "{", "}", ("//",)), f"{path}: unbalanced DCL braces"


def check_input_ui():
    dcl = load(DCL)
    pld = load(PLD)
    for key in RETIRED_KEYS:
        assert f'key = "{key}"' not in dcl, f"DCL still declares {key}"
        assert f'action_tile "{key}"' not in pld, f"pld still binds {key}"
        assert f'gui-lay-count-fill "{key}"' not in pld, f"pld still fills {key}"
    for label in RETIRED_INPUTS:
        assert f'label = "{label}"' not in dcl, f"DCL still shows {label}"
    assert dcl.count('label = "Đường hiện trạng"') == 2
    assert 'label = "Nối nét thấp"' not in dcl and 'label = "nối nét thấp"' not in dcl
    for key in RETAINED_KEYS:
        assert dcl.count(f'key = "{key}"') == 1, f"DCL must declare {key} once"
        assert f'action_tile "{key}"' in pld, f"pld must bind {key}"
        assert f'gui-lay-count-fill "{key}"' in pld, f"pld must fill {key}"
    for button in RETAINED_BUTTONS:
        assert dcl.count(f'key = "{button}"') == 1, f"DCL must show {button} once"
        assert f'action_tile "{button}"' in pld, f"pld must route {button}"
    op = form_text(pld, "gui-op")
    for button in RETAINED_BUTTONS:
        slug = button[len("op_"):]
        assert f'"{slug}"' in op, f"gui-op allowlist lost {slug}"


def check_key_registries():
    # Compare literal values, whether UTF-8 text or legacy-safe LISP escapes.
    keys = re.sub(r"\\U\+([0-9A-Fa-f]{4})", lambda m: chr(int(m[1], 16)), load(KEYS))
    common = form_text(keys, "gui-common-keys")
    multi = form_text(keys, "gui-multi-keys")
    for label in RETIRED_INPUTS:
        assert f'"{label}"' not in common, f"gui-common-keys still has {label}"
        assert f'"{label}"' not in multi, f"gui-multi-keys still has {label}"
    for label in ("K98", "Bo K95"):
        assert f'"{label}"' in common and f'"{label}"' in multi
    assert "(tb-noi-lab)" in common and "(tb-noi-lab)" in multi
    seed = form_text(keys, "gui-seed")
    assert '(list "Lề GC" "Mặt đường" "Taluy" "Đáy đắp")' in seed, \
        "gui-seed must retire both inputs"
    assert '(member (car pair) (list "Taluy" "Đáy đắp"))' in seed, \
        "gui-seed must purge every retired sample row"
    assert "(setq *GUI-LAY* (reverse keep))" in seed, "gui-seed must filter layers"
    assert "(setq *GUI-ROWS* (reverse keep))" in seed, "gui-seed must filter rows"
    assert "(listp pair)" in seed, "gui-seed row filter must guard list access"


def check_snapshot_retirement():
    snap = re.sub(r"\\U\+([0-9A-Fa-f]{4})", lambda m: chr(int(m[1], 16)), load(SNAP))
    ok = form_text(snap, "gui-snap-ok")
    assert '(member key (list "Lề GC" "Mặt đường" "Taluy" "Đáy đắp"))' in ok, \
        "gui-snap-ok must validate retired keys as discardable data"
    assert "(gui-snap-lay val)" in ok, "retired keys must keep layer-string validation"
    save = form_text(snap, "gui-snap-save")
    loadf = form_text(snap, "gui-snap-load")
    assert "(foreach key (gui-common-keys)" in save, "save must enumerate common keys only"
    assert "(member key (gui-common-keys))" in loadf, "load must enumerate common keys only"
    for label in RETIRED_INPUTS:
        assert f'"{label}"' not in save and f'"{label}"' not in loadf, \
            f"{label} must not be saved or restored"


def check_role_veto_removed():
    topo = load(TOPO)
    trace = load(TRACE)
    k98 = load(K98)
    for name in ROLE_HELPERS:
        assert not has(topo + trace, name), f"{name} still defined or called"
    bucket = form_text(trace, "cp-dap-trace-bucket-job")
    for token in ('"Taluy"', "gui-lay-get", "cp-dap-trace-fill-side", "taluy"):
        assert token not in bucket, f"bucket job still depends on {token}"
    assert "(cp-dap-trace-pick comp first edges)" in bucket
    pick = form_text(trace, "cp-dap-trace-pick")
    assert re.search(r"\(cp-dap-trace-anchor\s+[A-Za-z0-9_-]+\s+first\s+comp\)", pick), \
        "selector must keep the canonical first-layer anchor rule"
    assert "(cp-dap-trace-walk (car dir) (cadr dir) edges)" in pick
    assert "(cp-dap-trace-area (car walk))" in pick
    assert "(setq picked walk)" in pick
    assert "(list (list (car edge) (cadr edge)) (list (cadr edge) (car edge)))" in pick
    assert has_def(trace, "cp-dap-trace-jobs")
    boundary = load(BOUNDARY)
    for name in ("cp-dap-trace-jobs", "cp-dap-trace-taken", "cp-dap-trace-make"):
        assert has(boundary, name), f"Bo K95 lost live {name}"
    for name in ("cp-dap-path", "cp-dap-audit-points", "cp-dap-trace-walk"):
        assert has(trace + topo, name), f"live trace helper {name} missing"
    assert not has(k98, "cp-dap-items"), "obsolete cp-dap-items comment remains"
    for name in ("cp-dap-owner-p", "cp-dap-point-p", "cp-ray-at"):
        assert has(k98, name), f"K98 shared helper {name} lost"
    doc = (ROOT / "docs" / "autolisp.md").read_text(encoding="utf-8")
    assert "cp-dap-pt" not in doc, "obsolete source-pair note remains in docs"
    readme = (ROOT / "README.md").read_text(encoding="utf-8")
    for label in ("Nối nét thấp", "K98", "Bo K95"):
        assert label in readme, f"README lost drawing input {label}"
    assert "Role `Taluy` có sẵn chỉ phân loại" not in readme, \
        "README still promises Taluy role classification"
    assert "dữ liệu cài đặt lịch sử" in readme, \
        "README must describe safe discard of retired settings"


def check_legacy_removed():
    texts = {path: load(path) for path in SRC.rglob("*.lsp")}
    for name in LEGACY_27 + ROLE_HELPERS:
        hits = [str(path) for path, text in texts.items() if has(text, name)]
        assert not hits, f"{name} still referenced in {hits}"
    audit = texts[AUDIT]
    assert not re.search(r"\(defun\s", audit, re.I), "dap-audit must be comment-only"
    for name in ("cp-dap-pt", "cp-dap-valid", "cp-dap-view-box"):
        readme = (ROOT / "README.md").read_text(encoding="utf-8")
        assert name not in readme and name not in (ROOT / "docs" / "autolisp.md").read_text(encoding="utf-8"), \
            f"{name} still documented"


def check_shared_helpers():
    jobs = load(JOBS)
    records = load(RECORDS)
    trace = load(TRACE)
    topo = load(TOPO)
    for name in SHARED_JOBS:
        assert has_def(jobs, name), f"shared job helper {name} missing"
    for name in SHARED_RECORDS:
        assert has_def(records, name), f"shared record helper {name} missing"
    for name in ("cp-dap-trace-walk", "cp-dap-trace-anchor", "cp-dap-trace-anchor-components",
                 "cp-dap-trace-simple-p", "cp-dap-trace-taken", "cp-dap-trace-make"):
        assert has_def(trace + topo, name), f"live trace definition {name} missing"
    k98 = load(K98)
    for name in ("cp-dap-owner-p", "cp-dap-point-p", "cp-ray-at"):
        assert has(k98, name), f"K98 consumer link to {name} missing"


def check_dispatch_and_safety():
    boundary = load(BOUNDARY)
    k98 = load(K98)
    trace = load(TRACE)
    for name in ("cp-dap-trace-jobs", "cp-dap-trace-taken", "cp-dap-trace-make",
                 "cp-pocket", "cp-zoom-pt", "cp-bo-one", "cp-k98-taken", "cp-out-here"):
        assert has(boundary, name), f"cp-bo-run lost {name}"
    for name in LEGACY_27:
        assert not has(boundary, name), f"cp-bo-run still calls {name}"
    for local in ("daplast", "dapbox", "dapnoview", "dapview", "bottomlays"):
        assert not re.search(r"\b" + local + r"\b", boundary), f"obsolete local {local} remains"
    assert "(cp-pocket cell pick)" in norm(boundary), "native pocket dispatch changed"
    assert "(cp-zoom-pt pick far cbox grp)" in norm(boundary), "native zoom dispatch changed"
    assert "dapfail" in boundary, "DAP ownership stop flag lost"
    for guard in ("cp-undo-ready", "cp-undo-close", '"CLAYER"', '"OSMODE"',
                  '"CMDECHO"', '"HPGAPTOL"', "*error*"):
        assert guard in boundary, f"lifecycle guard {guard} missing"
    for name in ("cp-dap-owner-p", "cp-dap-point-p", "cp-ray-at", "cp-pocket"):
        assert has(k98 + boundary, name), f"shared helper link {name} missing"
    assert "(equal actual (append pts (list (car pts))))" in norm(trace), \
        "DAP readback comparison missing"
    assert "(cp-reg-same-space en src)" in norm(trace), "DAP space readback missing"


def check_manifest_and_command():
    entry = load(SRC / "hoang_566.lsp")
    match = re.search(r"\(setq\s+\*H566-MODULES\*\s*'", entry)
    assert match, "H566 module manifest missing"
    modules = re.findall(r'"([^"]+\.lsp)"', form_at(entry, match.start()))
    assert len(modules) == 46, f"manifest must keep 46 modules, found {len(modules)}"
    assert len(set(modules)) == 46, "manifest has duplicate module paths"
    for rel in modules:
        assert (SRC / rel).is_file(), f"manifest path missing: {rel}"
    assert "functions/dap-audit.lsp" in modules, "dap-audit compatibility path removed"
    commands = set()
    for path in SRC.rglob("*.lsp"):
        commands.update(re.findall(r"\(defun\s+(c:[^\s()]+)", load(path), re.I))
    assert [name.lower() for name in commands] == ["c:h566"], \
        f"public command surface changed: {sorted(commands)}"


INPUTS = (check_input_ui, check_key_registries, check_snapshot_retirement,
          check_encoding_and_balance)
LIVE = (check_role_veto_removed,)
FULL = (check_legacy_removed, check_shared_helpers, check_dispatch_and_safety,
        check_manifest_and_command)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--inputs-only", action="store_true")
    parser.add_argument("--live-only", action="store_true")
    args = parser.parse_args()
    print("OFFLINE SOURCE-CONTRACT CHECKS ONLY - NOT AUTOCAD ACCEPTANCE")
    groups = []
    if args.inputs_only and not args.live_only:
        groups = [("inputs", INPUTS)]
    elif args.live_only and not args.inputs_only:
        groups = [("live", LIVE)]
    else:
        groups = [("inputs", INPUTS), ("live", LIVE), ("full", FULL)]
    count = 0
    for name, checks in groups:
        for check in checks:
            check()
            count += 1
        print(f"PASS: {name} offline source-contract checks")
    print(f"PASS: {count} offline checks, no AutoCAD/DWG execution")
    return 0


if __name__ == "__main__":
    sys.exit(main())
