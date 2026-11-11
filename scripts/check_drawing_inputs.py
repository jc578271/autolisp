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

RETIRED_INPUTS = ("Đáy đắp",)
RETIRED_KEYS = ("f_daydap",)
RETAINED_KEYS = ("f_noinet", "f_taluy", "f_k98", "f_bok95")
RETAINED_BUTTONS = (
    "op_bienk98", "op_morongbienk98", "op_danhcap", "op_bok98",
    "op_bolopdap", "op_cpdg", "op_dongtk", "op_xoacongtrinhphu",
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
    assert dcl.count('label = "Taluy"') == 1, "DCL must show Taluy once"
    assert dcl.count('label = "Đường hiện trạng"') == 2
    assert 'label = "Nối nét thấp"' not in dcl and 'label = "nối nét thấp"' not in dcl
    for key in RETAINED_KEYS:
        assert dcl.count(f'key = "{key}"') == 1, f"DCL must declare {key} once"
        assert f'action_tile "{key}"' in pld, f"pld must bind {key}"
        assert f'gui-lay-count-fill "{key}"' in pld, f"pld must fill {key}"
    assert 'action_tile "f_taluy" "(gui-request "pld" "Taluy" "layers")"' in pld.replace(chr(92), ""), \
        "Taluy must reuse the layer dialog request path"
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
    assert '"Taluy"' in common and '"Taluy"' in multi, \
        "Taluy must remain a common multi-layer input"
    for label in ("K98", "Bo K95"):
        assert f'"{label}"' in common and f'"{label}"' in multi
    assert "(tb-noi-lab)" in common and "(tb-noi-lab)" in multi
    seed = form_text(keys, "gui-seed")
    assert '(list "Lề GC" "Mặt đường" "Đáy đắp")' in seed, \
        "gui-seed must retire the other role/input keys but preserve live Taluy layers"
    assert '(member (car pair) (list "Taluy" "Đáy đắp"))' in seed, \
        "gui-seed must purge stale Taluy and Đáy đắp samples"
    assert '(foreach old (list "Lề GC" "Mặt đường" "Đáy đắp")' in seed, \
        "gui-seed must retire other role/input layer lists"
    assert "(setq *GUI-LAY* (reverse keep))" in seed, "gui-seed must filter layers"
    assert "(setq *GUI-ROWS* (reverse keep))" in seed, "gui-seed must filter rows"
    assert "(listp pair)" in seed, "gui-seed row filter must guard list access"


def check_snapshot_retirement():
    snap = re.sub(r"\\U\+([0-9A-Fa-f]{4})", lambda m: chr(int(m[1], 16)), load(SNAP))
    ok = form_text(snap, "gui-snap-ok")
    assert '(member key (list "Lề GC" "Mặt đường" "Đáy đắp"))' in ok, \
        "gui-snap-ok must validate only the other retired keys as discardable data"
    assert "(gui-snap-lay val)" in ok, "retired keys must keep layer-string validation"
    assert '(member key (gui-common-keys))' in ok, \
        "live Taluy must use the common-key layer-list validator"
    save = form_text(snap, "gui-snap-save")
    loadf = form_text(snap, "gui-snap-load")
    assert "(foreach key (gui-common-keys)" in save, "save must enumerate common keys only"
    assert "(member key (gui-common-keys))" in loadf, "load must enumerate common keys only"
    assert "(gui-snap-lay (gui-lay-get key))" in save, \
        "snapshot save must persist cleared Taluy as nil through the generic field loop"
    assert "(cons key (gui-snap-lay val))" in loadf, \
        "snapshot load must restore Taluy through the generic field loop"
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
    assert len(modules) == 47, f"manifest must contain 47 modules, found {len(modules)}"
    assert len(set(modules)) == 47, "manifest has duplicate module paths"
    action = "actions/xoacongtrinhphu.lsp"
    assert modules.count(action) == 1, f"manifest must load {action} exactly once"
    assert modules.index(action) == modules.index("actions/boundary.lsp") + 1, \
        "auxiliary cleanup action must follow actions/boundary.lsp"
    for rel in modules:
        assert (SRC / rel).is_file(), f"manifest path missing: {rel}"
    assert "functions/dap-audit.lsp" in modules, "dap-audit compatibility path removed"
    commands = set()
    for path in SRC.rglob("*.lsp"):
        commands.update(re.findall(r"\(defun\s+(c:[^\s()]+)", load(path), re.I))
    assert [name.lower() for name in commands] == ["c:h566"], \
        f"public command surface changed: {sorted(commands)}"


def check_aux_cleanup_contracts():
    action_path = SRC / "actions" / "xoacongtrinhphu.lsp"
    assert action_path.is_file(), "auxiliary cleanup action missing"
    action = load(action_path)
    assert balanced(action, "(", ")", (";",)), "auxiliary action has unbalanced forms"
    dcl = load(DCL)
    pld = load(PLD)
    assert dcl.count('key = "op_xoacongtrinhphu"') == 1, \
        "DCL must expose the auxiliary cleanup button once"
    pld_callback = pld.replace(chr(92), "")
    assert '(gui-request "pld" "xoacongtrinhphu" "op")' in pld_callback, \
        "button must enqueue only the allowlisted operation"
    dispatch = form_text(pld, "gui-op")
    assert '(= key "xoacongtrinhphu") (h566-op-xoacongtrinhphu)' in dispatch, \
        "gui-op must explicitly dispatch the new action"

    for name in ("h566-op-xoacongtrinhphu", "xcp-registration-evidence",
                 "xcp-hidden-source-census", "xcp-sources", "xcp-taluy-layers",
                 "xcp-atom-components", "xcp-atom-source-p", "xcp-body-atom-p",
                 "xcp-merge-source-rows", "xcp-source-row", "xcp-components",
                 "xcp-window-contains-p", "xcp-source-snapshot", "xcp-preview",
                 "xcp-delete", "xcp-revalidate-after-delete"):
        assert has_def(action, name), f"auxiliary action contract missing {name}"
    op = form_text(action, "h566-op-xoacongtrinhphu")
    for token in ("*GUI-FROM*", "*GUI-WIN*", "*GUI-ZONE*",
                  "cp-undo-ready", "cp-undo-close", "xcp-preview", "xcp-delete",
                  "xcp-hidden-source-census", "xcp-revalidate-after-delete",
                  '"OSMODE"', '"CMDECHO"', '"CLAYER"'):
        assert token in op, f"action lifecycle guard missing {token}"
    registrations = form_text(action, "xcp-registration-evidence")
    registration_raw = form_at(action, re.search(r"\(defun\s+xcp-registration-evidence\s", action).start())
    raw_loop_start = registration_raw.index("(while (and (< i (sslength rawss))")
    raw_loop = form_at(registration_raw, raw_loop_start)
    for token in ("snap (assoc en (cadr witness))", "ed (if snap (cadr snap))",
                  "sp (if snap (caddr snap))", "(cp-reg-app-of ed)", "(numberp sp)"):
        assert token in norm(raw_loop), f"registration raw census must reuse complete witness row: {token}"
    assert "xcp-read" not in raw_loop and "xcp-space-of" not in raw_loop, \
        "raw registration census must not reacquire witnessed DXF/XDATA or OwnerID"
    marker_loop_start = registration_raw.index("(foreach en raw-current", registration_raw.index('"xcp-reg-pairs"'))
    marker_loop = form_at(registration_raw, marker_loop_start)
    assert "snap (assoc en (cadr witness))" in norm(marker_loop), \
        "marker proof snapshots must reuse the matching complete witness row"
    assert "(xcp-source-snapshot en)" not in marker_loop \
        and "(null snap)" in marker_loop \
        and "(if snap" in norm(marker_loop) \
        and "(append snapshots (list snap))" in norm(marker_loop), \
        "marker snapshots must preserve order and fail rather than reacquire or omit"
    for token in ("cp-reg-marks", "cp-reg-recs", "cp-reg-space-p", "xcp-space-of"):
        assert token in registrations, f"registration evidence missing {token}"
    reader = form_text(action, "xcp-read")
    for token in ('(vla-GetXData obj ""', "cp-reg-com-val", "(length codes)",
                  "(length vals)", "1001", "(reverse apps)", "(cons -3 (cadr fast))",
                  '(vl-string-search "?" value)', '(list en \'("*"))'):
        assert token in reader, f"complete all-app XDATA reader missing {token}"
    assert 'obj "H566REG"' not in reader, "snapshots must not omit other applications"
    choice = form_at(reader, reader.index("(if (and (not (vl-catch-all-error-p fast)) fast)"))
    fast_start = choice.index("(progn ")
    fast_branch = form_at(choice, fast_start)
    assert "*XCP-XDATA-FAST*" in fast_branch and "*XCP-XDATA-NATIVE*" not in fast_branch, \
        "native fallback must not run after a successful full read"
    assert choice[fast_start + len(fast_branch):].lstrip().startswith(
        "(progn (setq *XCP-XDATA-NATIVE*"), "native fallback must be the failed-read branch"
    assert "(while " not in reader, "XDATA decoding must use bounded list traversal"
    assert "1004" not in reader, "binary XDATA must use the lossless native fallback"
    assert action.count('(list en \'("*"))') == 1, \
        "full native filtered entget must be confined to the reader's fallback"
    assert '\'("H566REG")' not in action, \
        "the action must not repeat slow H566REG-filtered native reads"
    for name in ("xcp-source-snapshot", "xcp-snapshot-live-p"):
        checked = form_text(action, name)
        assert "xcp-read" in checked, f"{name}: use the complete fast reader"
    assert "xcp-read" not in registrations, \
        "registration evidence must consume its complete witness instead of reacquiring"
    assert registrations.index("(xcp-registration-witness)") \
        < registrations.index("'cp-reg-marks") \
        < registrations.index("(cp-reg-recs marks)") \
        < registrations.index("(xcp-registration-current-p "), \
        "capture before shared decoding and keep the fresh post-decode seal"
    assert "(xcp-registration-current-p (list \"ok\" recs snapshots keys (cadr witness)))" in registrations, \
        "publish registration records only after a fresh complete input seal"
    sources = form_text(action, "xcp-sources")
    assert "(cp-reg-app-of (cadr snap))" in sources and "(null snap)" in sources, \
        "source provenance must come from a successful complete snapshot"
    assert "(cadr fresh)" in form_text(action, "xcp-delete"), \
        "deletion must reuse the fresh complete snapshot, not filter XDATA again"
    snapshot = form_text(action, "xcp-snapshot-live-p")
    for token in ("(equal (cadr snap) ed)", "(equal (caddr snap) sp)",
                  "(equal (cadddr snap) (cdr (assoc 8 ed)))"):
        assert token in snapshot, f"fresh complete snapshot comparison missing {token}"
    assert "build=261110-r04-header-columns-8" in op, "the actual loaded action must identify this build"
    for label in ("xcp-reg-census", "xcp-reg-decode", "xcp-reg-pairs", "xcp-reg-snapshots"):
        assert f'"{label}"' in registrations, f"missing evidence substage timer {label}"
    for counter in ("*XCP-XDATA-FAST*", "*XCP-XDATA-NATIVE*"):
        assert counter in op[:op.index(")")] and f"{counter} 0" in op, \
            "XDATA read counters must reset and remain action-local"
        assert counter in reader, "the full reader must distinguish fast/native reads"
    native_owner = form_text(action, "xcp-owner-ref")
    for token in ("102", "330", "(= depth 0)", "(1+ depth)", "(1- depth)",
                  '"BLOCK_RECORD"', "(null bad)"):
        assert token in native_owner, f"context-aware native owner read missing {token}"
    assert "(assoc 330" not in native_owner, \
        "the first 330 can be a reactor, not the native owner"
    native_space = form_text(action, "xcp-space-of")
    for token in ("*LTQ-SPACES*", "xcp-owner-ref", "*XCP-OWNERS*",
                  "(assoc owner *XCP-OWNERS*)", "(ltq-space-of en)", "(cons owner sp)"):
        assert token in native_space, f"per-owner identity bridge missing {token}"
    assert "*XCP-OWNERS* nil" in op and "*XCP-OWNERS*" in op[:op.index(")")], \
        "owner identity cache must be local to the action and reset each run"
    for name in ("xcp-zone-owner", "xcp-hidden-source-census", "xcp-source-snapshot",
                 "xcp-snapshot-live-p", "xcp-sources", "xcp-registration-evidence", "xcp-delete"):
        checked = form_text(action, name)
        assert "xcp-space-of" in checked and "ltq-space-of" not in checked, \
            f"{name}: read current native ownership without per-entity COM conversion"
    assert "*LTQ-SPACES* nil" in registrations \
        and "(cons (cons en sp) *LTQ-SPACES*)" in registrations, \
        "marker OwnerID cache must be filled from fresh reads and reset per evidence scan"
    census_start = registrations.index("(if (and (null bad) rawss)")
    census = form_at(registrations, census_start)
    assert registrations[census_start + len(census):].lstrip().startswith("(cond "), \
        "registration status must be returned after the marker scan, not in its else branch"
    gui_path = form_text(load(SRC / "screens" / "main.lsp"), "gui-path")
    assert gui_path.index("*H566-LOAD-ROOT*") < gui_path.index("C:/h566/hoang_566.dcl"), \
        "an explicit load root must resolve its matching DCL before the old installation"
    components = form_text(action, "xcp-components")
    assert components.startswith("(defun xcp-components (sources regs talays /"), \
        "R-02 slope roles must be an explicit classifier input"
    for token in ("cp-dap-trace-path-edges", "cp-dap-trace-node",
                  "xcp-atom-components", "xcp-body-atom-p atom talays",
                  "xcp-atom-source-p", "cp-dap-trace-edge-touch",
                  "xcp-guide-contact-p", "xcp-merge-source-rows body-sources body-rows",
                  "retained-body-atoms"):
        assert token in components, f"R-02 exact body/slope classifier contract missing {token}"
    body_filter = form_text(action, "xcp-body-atom-p")
    assert "(not (bc-lay-has (cadr src) talays))" in body_filter, \
        "body atoms must exclude slope-only provenance"
    freeze = components.index(";; Freeze the retained body atom set")
    extension = components.index(";; A slope source is retained only by direct contact")
    assert freeze < extension and components.count("(setq retained-body-atoms") == 1, \
        "slope extension must use a fixed body seed and never grow through kept slopes"
    assert "(foreach body-atom retained-body-atoms" in components \
        and "(cp-dap-trace-edge-touch atom body-atom)" in components, \
        "slope retention must require direct exact contact with retained body atoms"
    selector = form_text(action, "xcp-taluy-layers")
    for token in ('(gui-lay-get "Taluy")', '(gui-field-layers "Taluy")',
                  '(substr raw 1 1)', '(vl-string-search ",," raw)',
                  "(tb-lay-wild lay)", '(vl-string-search "#" lay)',
                  '(vl-string-search "@" lay)', '(vl-string-search "." lay)',
                  '(vl-string-search "~" lay)', '(vl-string-search "[" lay)',
                  '(vl-string-search "]" lay)', "(bc-lay-has lay seen)",
                  "(bc-lay-has lay layers)", "(xcp-layer-state lay)",
                  '(list "ok" talays)'):
        assert token in selector, f"configured Taluy validation missing {token}"
    for token in ("ssget", "ssname", "ssmemb", "entsel", "*GUI-ZONE*",
                  "cp-reg-app-of", "Enter de xong"):
        assert token not in selector, f"Taluy validation must not sample sources: {token}"
    op = form_text(action, "h566-op-xoacongtrinhphu")
    source_call = op.index("(xcp-sources (cadr layers) owner)")
    taluy_call = op.index("(setq talay-result (xcp-taluy-layers (cadr layers)))")
    components_call = op.index("(xcp-components sources reg talays)")
    assert source_call < taluy_call < components_call, \
        "configured Taluy validation must precede classification"
    assert "(= (length talays) (length (cadr layers)))" in op, \
        "refuse when every configured finishing layer is classified as slope"
    assert '(setq status (car proof))' in op and '(= status "ready")' in op, \
        "the action must consume the ready proof without synthesizing consent"
    assert "answer" not in op and '"yes"' not in op and '"no"' not in op, \
        "obsolete preview-consent states must be removed"
    assert len(re.findall(r"\(xcp-components(?:\s|\))", action, re.I)) == 1, \
        "the cleanup action must remain the sole xcp-components caller"
    for path in SRC.rglob("*.lsp"):
        if path != action_path:
            assert not re.search(r"\(xcp-components(?:\s|\))", load(path), re.I), \
                f"unexpected xcp-components caller in {path}"
    window = form_text(action, "xcp-window-contains-p")
    assert "trans" in window and "*GUI-WIN*" in window, \
        "whole-entity containment must use the captured UCS window"
    preview = form_text(action, "xcp-preview")
    assert "sssetfirst" in preview, "preview must highlight and restore the exact delete set"
    for token in ("getkword", "initget", "Yes", "No"):
        assert token not in preview, f"automatic preview must not prompt for consent: {token}"
    restore = preview.index("(setq res (vl-catch-all-apply 'sssetfirst (list (car oldfirst) (cadr oldfirst))))")
    ready = preview.index('(T (list "ready" deletes srcsnaps regs state context owner zonehandles *GUI-WIN* headers))')
    assert restore < ready, "ready proof must follow successful selection restoration"
    assert '(list "none" nil srcsnaps regs state context owner zonehandles *GUI-WIN* headers)' in preview, \
        "empty geometry/header targets must remain a no-Undo no-op proof"
    for name in ("xcp-zone-owner", "xcp-sources"):
        scan = form_text(action, name)
        loop = form_at(scan, scan.index("(while "))
        assert loop.endswith("(setq i (1+ i)))"), \
            f"{name}: advance every selection item outside the layer conditional"
        tail = scan[scan.index(loop) + len(loop):]
        assert "(cond " in tail or "(if bad " in tail, \
            f"{name}: return the result after the selection loop"
    context = form_text(action, "xcp-context")
    assert "vla-get-ObjectID" not in context and "vla-get-FullName" in context, \
        "AcadDocument identity must not use the unsupported ObjectID property"
    deletion = form_text(action, "xcp-delete")
    for token in ("entdel", "xcp-source-snapshot", "H566REG", "xcp-space-of"):
        assert token in deletion, f"owned-delete revalidation missing {token}"
    assert "journal" not in deletion[:deletion.index(")")].split(), \
        "delete helper must not hide the action's partial-erasure journal"
    readback_start = deletion.index("(if (null bad) (progn (foreach en deletes")
    readback = form_at(deletion, readback_start)
    assert deletion[readback_start + len(readback):].lstrip().startswith(
        "(list (null bad) journal bad)"), \
        "delete status/journal must be returned after readback, not in its else branch"
    erased = form_text(action, "xcp-erased-p")
    for token in ("entget", "vl-catch-all-apply", "vl-catch-all-error-p", "(null ed)"):
        assert token in erased, f"native erased-state confirmation missing {token}"
    assert "h566-live-p" not in deletion + form_text(action, "xcp-revalidate-after-delete"), \
        "erased-target checks must not use the COM/full-drawing liveness fallback"
    assert '(= (length journal) (length (cadr proof)))' in op, \
        "success must require the full approved erasure journal"
    assert '(setq journal (cadr result))' not in op, \
        "a malformed helper return must never overwrite the action-owned journal"
    for label in ("xcp-registration-evidence", "xcp-sources", "xcp-components",
                  "xcp-proof", "xcp-revalidate", "xcp-erase-readback", "xcp-total"):
        assert f'"{label}"' in op, f"missing native phase timer {label}"
    assert '" registrations=" (itoa (length (nth 3 regs)))' in preview, \
        "normal diagnostics must count registrations rather than print the entire index"


def check_header_cleanup_contracts():
    action_path = SRC / "actions" / "xoacongtrinhphu.lsp"
    action = load(action_path)
    decoded = re.sub(r"\\U\+([0-9A-Fa-f]{4})",
                     lambda m: chr(int(m[1], 16)), action)
    for name in ("xcp-header-input", "xcp-header-zone-owner",
                 "xcp-header-coordinate", "xcp-header-entity-inside-p",
                 "xcp-header-block-evidence", "xcp-header-text-groups",
                 "xcp-header-layout-p", "xcp-header-scan",
                 "xcp-header-evidence", "xcp-header-layer-union",
                 "xcp-header-protected-handles", "xcp-header-protected-p",
                 "xcp-header-authorized-p",
                 "xcp-header-target-current-p"):
        assert has_def(action, name), f"definition {name} missing"

    # Split source forms only; do not evaluate Lisp or emulate AutoCAD.
    def source_items(form):
        items = []
        pos = 1
        while pos < len(form) - 1:
            if form[pos].isspace():
                pos += 1
                continue
            if form[pos] == ";":
                end = form.find("\n", pos)
                pos = len(form) if end < 0 else end + 1
                continue
            start = pos
            while form[pos] == "'":
                pos += 1
            if form[pos] == "(":
                pos += len(form_at(form, pos))
            elif form[pos] == '"':
                pos += 1
                while pos < len(form):
                    if ord(form[pos]) == 92:
                        pos += 2
                    elif form[pos] == '"':
                        pos += 1
                        break
                    else:
                        pos += 1
            else:
                while pos < len(form) and not form[pos].isspace() and form[pos] not in "();":
                    pos += 1
            assert pos > start, "source item must advance"
            items.append(form[start:pos])
        return items

    for match in re.finditer(r"\((if|setq)\s", action):
        items = source_items(form_at(action, match.start()))
        if items[0] == "if":
            assert len(items) in (3, 4), \
                f"source if arity at line {action.count(chr(10), 0, match.start()) + 1}"
        else:
            assert len(items) % 2 == 1 and all(
                not item.startswith("(") for item in items[1::2]), "source setq pairing"
    for match in re.finditer(r"\(defun\s+(xcp-header-[^\s()]+|h566-op-xoacongtrinhphu)\s", action):
        nested = re.findall(r"\(defun\s+([^\s()]+)", form_at(action, match.start()))[1:]
        assert nested == (["*error*"] if match[1] == "h566-op-xoacongtrinhphu" else []), \
            f"unexpected nested definition in {match[1]}"

    input_form = form_text(decoded, "xcp-header-input")
    assert '(gui-lay-get "Lý trình")' in input_form
    assert '(gui-field-layers "Lý trình")' in input_form
    for token in ("tb-lay-wild", "xcp-protected-layer-p", "xcp-layer-state"):
        assert token in input_form, f"header input must validate exact safe layer: {token}"

    header_forms = " ".join(form_text(action, name) for name in (
        "xcp-header-coordinate", "xcp-header-layout-p", "xcp-header-block-evidence",
        "xcp-header-scan"))
    assert not re.search(r"\(or\s+\(cdr\s+\(assoc", header_forms), \
        "AutoLISP or returns Boolean, not a DXF value/default"
    value = form_text(action, "xcp-header-value")
    assert "(cdr pair) fallback" in value, "DXF defaults must return the value, not T"
    layout = form_text(action, "xcp-header-layout-p")
    assert "(cpg-allnum flat)" in layout and "(cpg-allnum (vl-string->list" not in layout, \
        "cpg-allnum requires a string, not its character list"
    assert "(cpg-flat txt)" not in layout, "do not turn Cọc: 7 into bare numeric text"
    assert '(car blockev) "ok"' not in layout and "(car (cadr blockev))" not in layout, \
        "symbol records contain unwrapped block identity/evidence, not an ok tuple"
    definition = form_text(action, "xcp-header-definition-snapshot")
    for token in ('"HEADER-DEFINITION"', '"BLOCK_RECORD"', "tblsearch", "entnext", "xcp-read"):
        assert token in definition, f"typed complete block-definition snapshot missing {token}"
    live = form_text(action, "xcp-snapshot-live-p")
    assert '"HEADER-DEFINITION"' in live and "xcp-header-definition-snapshot" in live, \
        "definition witnesses need fresh full membership/data readback, not entity OwnerID"
    assert "xcp-header-definition-live-p" in live, \
        "deleting an owned INSERT changes BLOCK_RECORD BLKREFS, not the symbol geometry"
    assert "(equal snap fresh)" in live and "(and owned journal" in live, \
        "no-journal and post-Undo definition comparisons must remain exact"
    record = form_text(action, "xcp-header-record-stable")
    for token in ('"{BLKREFS"', '"BLOCK_RECORD"', '(= code 331)',
                  '(= depth 0)', '(member value journal)', '(xcp-erased-p value)',
                  'seen', '(= depth 0)', '(null bad)'):
        assert token in record, f"context-aware own-reference delta guard missing {token}"
    assert 'vl-remove-if' not in record, "never discard all group-331 references"
    definition_live = form_text(action, "xcp-header-definition-live-p")
    for token in ('journal', 'xcp-header-record-stable', '(equal (car snap) (car fresh))',
                  '(equal (nth 0 before) (nth 0 after))',
                  '(equal (nth 1 before) (nth 1 after))',
                  '(equal (nth 3 before) (nth 3 after))'):
        assert token in definition_live, f"complete stable definition comparison missing {token}"
    coordinate = form_text(action, "xcp-header-coordinate")
    for token in ("kg-text-x", "trans", "assoc 10", "assoc 11", "xcp-header-value"):
        assert token in coordinate, f"native header coordinate contract missing {token}"
    inside = form_text(action, "xcp-header-entity-inside-p")
    for token in ("vla-GetBoundingBox", "vlax-ename->vla-object", "cp-reg-com-val",
                  "xcp-window-contains-p", "trans", '"TEXT"', '"INSERT"', '"LINE"'):
        assert token in inside, f"full-entity UCS containment missing {token}"
    assert inside.count("xcp-window-contains-p") >= 2, \
        "all eight WCS bounding-box corners and LINE endpoints need strict containment"
    assert "(xcp-window-contains-p (list x y z))" in inside, \
        "pass WCS box corners to the helper that already transforms into UCS"
    assert "(list (list x y z) 0 1)" not in inside, \
        "do not transform bounding-box corners twice"

    block = form_text(action, "xcp-header-block-evidence")
    for token in ("tblobjname", "xcp-header-definition-snapshot", "IsDynamicBlock",
                  "HasAttributes", "(list :vlax-false nil)"):
        assert token in block, f"read-only plain block-definition proof missing {token}"
    assert "'(:vlax-false nil)" not in block, \
        "COM false must be its evaluated numeric value, not a quoted symbol"
    assert '(assoc 1 bed)' not in block, \
        "ordinary BLOCK may contain an empty Xref pathname; presence alone is not external"
    for token in ('(xcp-header-value bed 1 "")', '(= (type path) \'STR)',
                  '(/= path "")', '(/= flags 0)'):
        assert token in block, f"empty-path acceptance must retain external-block refusal: {token}"
    assert '(if (< (cadr tip) (cadr point)) -1.0 1.0)' in layout, \
        "prototype stem signature must preserve direction, not absolute body-dependent length"
    assert '(equal (cadr point) (cadr tip) 1e-6)' in layout, \
        "a zero-length header stem must not become a valid prototype"
    assert '(- (cadr tip) (cadr point))' not in layout, \
        "do not require every auxiliary stem to have the registered stem length"
    assert '(nth 11 sym)' in layout, "preserve the actual refused block-evidence reason"
    assert "(xcp-header-polyline-p ed)" in definition, \
        "native DauCo symbol uses LWPOLYLINE and must reach complete definition evidence"
    polyline = form_text(action, "xcp-header-polyline-p")
    for token in ('"LWPOLYLINE"', '(assoc 90 ed)', '(= code 10)',
                  "'(38 39 40 41 42 43)", '(member flags \'(0 1))',
                  '(<= count 12)', '(= count (length points))',
                  "xcp-finite-p", "(null bad)", "(0.0 0.0 1.0)"):
        assert token in polyline, f"bounded straight planar symbol-polyline validation missing {token}"
    assert "(entdel " not in polyline + definition and "(entmod " not in polyline + definition, \
        "symbol definitions are read-only witnesses, never edited or exploded"
    primitive_start = definition.index("((or (member typ")
    primitive = form_at(definition, primitive_start)
    assert '(and (= typ "LWPOLYLINE") (xcp-header-polyline-p ed))' in primitive, \
        "LWPOLYLINE must be admitted only through its own supported-shape guard"
    assert "(append items (list (list cur ed)))" in primitive, \
        "the complete native polyline definition must remain in the fingerprint"
    for token in ("(assoc -2 table)", "(null cur)", "(> n 0)",
                  "(member typ '(\"LINE\" \"ARC\" \"CIRCLE\"))", "xcp-owner-ref"):
        assert token in definition, f"complete supported definition walk missing {token}"
    assert "xcp-source-snapshot" not in definition, \
        "definition witnesses must not require a drawing-space numeric OwnerID"
    loop_start = layout.index("(foreach rec texts")
    text_loop = form_at(layout, loop_start)
    assert '(if (null style)' in text_loop, \
        "typography compatibility must be checked for every member of the column"

    groups = form_text(action, "xcp-header-text-groups")
    for token in ("1e-6", "vl-remove-if-not", "(nth 3 rec)", "(nth 5 rec)"):
        assert token in groups, f"fixed-axis grouping contract missing {token}"
    assert "(nth 6 rec)" not in groups and "(nth 4 rec)" not in groups, \
        "axis grouping must not split columns by style or Y position"
    row = form_text(action, "xcp-header-layout-p")
    for token in ("cpg-station-m", '"PROTECTED"',
                  "(length symbols)", "(length lines)", "1e-6"):
        assert token in row, f"conservative registered three-line layout check missing {token}"
    scan = form_text(action, "xcp-header-scan")
    for token in ("*GUI-ZONE*", "xcp-source-snapshot",
                  "xcp-header-block-evidence", "xcp-header-entity-inside-p",
                  "xcp-header-text-groups", "xcp-header-layout-p",
                  '"TEXT"', '"INSERT"', '"LINE"'):
        assert token in scan, f"header population/proof contract missing {token}"
    assert '(cadr block-result)' in scan and '(if blockev nil (cadr block-result))' in scan, \
        "scan must carry a rejected symbol definition's actual reason"
    assert '(setq layout (xcp-header-layout-p' in scan and '(setq reason (cadr layout))' in scan, \
        "retain the prototype comparison failure, not the earlier descriptor list"
    handles_builder = form_text(action, "xcp-header-protected-handles")
    assert handles_builder.startswith("(defun xcp-header-protected-handles (regs /")
    for token in ("cp-reg-stag", "cp-reg-sguide", "cp-reg-tdot", "cp-reg-bdot",
                  "cp-reg-tag", "cp-reg-gl"):
        assert token in handles_builder, f"registered exclusion set lost {token}"
    assert handles_builder.endswith("(reverse protected))"), \
        "protected handle order must match the original ordered list"
    protected = form_text(action, "xcp-header-protected-p")
    assert protected.startswith("(defun xcp-header-protected-p (members protected snaps /")
    for token in ("xcp-snapshot-find", "cp-reg-app-of", "(member h protected)",
                  "(null snap)", "(list hit protected)"):
        assert token in protected, f"fresh registered member protection missing {token}"
    for token in ("cp-reg-stag", "cp-reg-sguide", "cp-reg-tdot", "cp-reg-bdot",
                  "cp-reg-tag", "cp-reg-gl"):
        assert token not in protected, f"member authorization must not rebuild registration set: {token}"
    builder_call = "(xcp-header-protected-handles regs)"
    assert scan.count(builder_call) == 1, \
        "each fresh header scan must build its protected set exactly once"
    assert scan.index(builder_call) < scan.index("(foreach rec (cadr regs)") \
        and scan.index(builder_call) < scan.index("(while (and *GUI-ZONE*") , \
        "protected-set construction must happen before scan population/row loops"
    assert scan.count("(xcp-header-protected-p members protected-handles snaps)") == 2 \
        and "(xcp-header-protected-p allmembers protected-handles snaps)" in scan, \
        "all three scan protection checks must use the fresh scan-local set"
    authorized = form_text(action, "xcp-header-authorized-p")
    for token in ("xcp-header-protected-p", "xcp-header-entity-inside-p",
                  "xcp-snapshot-live-p", "(equal snap fresh)", "(nth 7 proof)",
                  "(xcp-header-protected-p (nth 1 row) (nth 4 headers) (nth 2 proof))"):
        assert token in authorized, f"typed header target authorization missing {token}"
    assert "(nth 3 proof)" not in authorized, \
        "authorization must reuse the existing protected-handles proof field"

    preview = form_text(action, "xcp-preview")
    for token in ("headers", "xcp-header-layer-union", "(nth 9 headers)",
                  "(nth 5 headers)", "srcsnaps", "xcp-snapshot-find",
                  "KEEP", "AUX", "PROTECTED", '"ready"', '"none"'):
        assert token in preview, f"appended header proof/diagnostic contract missing {token}"
    assert "getkword" not in preview and "initget" not in preview
    for token in ('"\\n[xcp] HEADER "', '"\\n[xcp] Header layer="', '(nth 4 hrow)',
                  "(mapcar 'xcp-handle (nth 1 hrow))"):
        assert token in preview, f"show actual configured header layer and per-column reason: {token}"
    revalidate = form_text(action, "xcp-revalidate")
    for token in ("(nth 9 proof)", "xcp-header-current-p", "xcp-header-layer-union",
                  "xcp-hidden-source-census"):
        assert token in revalidate, f"fresh header/input/prototype revalidation missing {token}"
    assert "xcp-header-evidence" in form_text(action, "xcp-header-current-p"), \
        "header revalidation must recensus fresh evidence"
    deletion = form_text(action, "xcp-delete")
    for token in ("xcp-header-authorized-p", "header-target", "entdel", "journal",
                  "xcp-snapshot-find", "xcp-revalidate"):
        assert token in deletion, f"shared typed erase/journal path missing {token}"
    assert deletion.index("xcp-header-authorized-p") < deletion.index("entdel")
    target_current = form_text(action, "xcp-header-target-current-p")
    for token in ("xcp-registration-evidence", "xcp-registration-current-p",
                  "xcp-hidden-source-census", "(foreach snap", "(foreach en"):
        assert token not in target_current, \
            "R-05 global evidence must be checked per batch, not per header entity"
    for token in ("xcp-context", "xcp-layer-snapshots", "xcp-zone-owner", "xcp-header-input",
                  "xcp-zone-handles", "*GUI-WIN*", "(nth 6 proof)", "owned",
                  '(getvar "CMDACTIVE")', '(getvar "UNDOCTL")',
                  "(vl-every 'xcp-erased-p journal)"):
        assert token in target_current, f"immediate header context/scope guard missing {token}"
    assert "(xcp-registration-current-p (nth 3 proof))" in revalidate \
        and "(xcp-header-current-p proof (nth 3 proof))" in revalidate, \
        "before the batch, freshly prove the original decoded registration/header dependencies"
    assert "xcp-registration-evidence" not in revalidate, \
        "unchanged complete inputs do not need repeated decoding before the same batch"
    assert len(re.findall(r"\(xcp-registration-evidence(?:\s|\))", action)) == 1, \
        "decode the complete original registration evidence once per operation"
    census = form_text(action, "xcp-registration-census")
    for token in ('"_X"', '"<OR"', '"OR>"', '"<AND"', '"AND>"',
                  '"H566REG"', '"H566_*"', '"TEXT,SOLID,LINE,CIRCLE"',
                  "vl-catch-all-apply", "ssget"):
        assert token in census, f"complete decoder/census input population missing {token}"
    marker_reader = form_text(load(SRC / "functions" / "registration-box.lsp"), "cp-reg-marks")
    for field in ('(cons 0 "TEXT,SOLID,LINE,CIRCLE")', '(cons 8 "H566_*")'):
        assert field in marker_reader and field in census, \
            "the fresh-input witness must stay aligned with the actual shared decoder filter"
    witness = form_text(action, "xcp-registration-witness")
    for token in ("xcp-registration-census", "xcp-source-snapshot",
                  "sslength", "ssname", "vl-catch-all-error-p", "(null snap)",
                  '(list "err"', '(list "ok" (reverse out))'):
        assert token in witness, f"all-space complete witness capture missing {token}"
    registrations = form_text(action, "xcp-registration-evidence")
    assert "(list \"ok\" recs snapshots keys (cadr witness))" in registrations, \
        "append the full decoder-input witness without changing existing evidence positions"
    assert registrations.index("(xcp-registration-witness)") \
        < registrations.index("'cp-reg-marks") \
        < registrations.index("(xcp-registration-current-p "), \
        "capture inputs before decoding and verify they stayed exact before publishing records"
    current = form_text(action, "xcp-registration-current-p")
    for token in ("(nth 4 regs)", '"ok"', "xcp-registration-census",
                  "vl-catch-all-error-p", "(sslength ss)", "(length snaps)",
                  "(ssmemb (car snap) ss)", "(xcp-snapshot-live-p snap)"):
        assert token in current, f"fresh full membership/DXF/XDATA/owner proof missing {token}"
    for token in ("cp-reg-marks", "cp-reg-recs", "xcp-registration-evidence", "journal",
                  "*XCP-REG", "vla-GetXData"):
        assert token not in current, f"reuse derived records only, never skip fresh evidence: {token}"
    deletion_raw = form_at(action, re.search(r"\(defun\s+xcp-delete\s", action).start())
    erase_loop = norm(form_at(deletion_raw, deletion_raw.index("(foreach en deletes")))
    for token in ("(xcp-header-target-current-p proof journal)",
                  "xcp-header-authorized-p", "xcp-source-snapshot", "entdel",
                  "xcp-erased-p", "(setq journal (append journal (list en)))"):
        assert token in erase_loop, f"immediate typed erase/journal guard missing {token}"
    assert deletion.index("(xcp-revalidate proof layers)") < deletion.index(erase_loop), \
        "the fresh complete proof must still be checked inside Undo before erasure"
    for token in ("getpoint", "getkword", "command", "command-s", "cp-cmd",
                  "xcp-registration-evidence", "xcp-registration-current-p",
                  "xcp-hidden-source-census"):
        assert not re.search(r"\(" + re.escape(token) + r"(?:\s|\))", erase_loop), \
            f"the contiguous native erase loop must not yield or rescan globally: {token}"
    readback_start = re.search(r"\(if \(null bad\)\s+\(progn\s+\(foreach en deletes", deletion_raw).start()
    readback = norm(form_at(deletion_raw, readback_start))
    for token in ("xcp-hidden-source-census", "(mapcar 'car (nth 4 proof))",
                  "(xcp-registration-current-p regs)", '(car hidden) "ok"',
                  "(foreach snap snaps", "(foreach snap (nth 2 regs)",
                  "xcp-snapshot-live-p", "(setq bad"):
        assert token in readback, f"final whole-batch evidence/rollback gate missing {token}"
    assert deletion.index(erase_loop) < deletion.index(readback) \
        < deletion.index("(list (null bad) journal bad)"), \
        "global evidence failure must return failure through the owned rollback path"
    for label in ("xcp-target-erase", "xcp-final-evidence"):
        assert f'"{label}"' in deletion, f"missing measured erase substage: {label}"
    after = form_text(action, "xcp-revalidate-after-delete")
    restored = form_text(action, "xcp-proof-restored-p")
    for form, label in ((after, "post-delete"), (restored, "rollback")):
        for token in ("(nth 2 proof)", "xcp-snapshot-live-p"):
            assert token in form, f"{label} readback must cover merged header snapshots"

    layer_union = form_text(action, "xcp-header-layer-union")
    assert "(nth 1 headers)" in layer_union
    op = form_text(action, "h566-op-xoacongtrinhphu")
    for token in ("xcp-header-input", "xcp-header-zone-owner", "xcp-header-evidence",
                  "xcp-header-layer-union", "261110-r04-header-columns-8",
                  "geometry-deleted", "header-deleted", "header-only"):
        assert token in op, f"header-only/partitioned lifecycle contract missing {token}"
    assert "(xcp-components sources reg talays)" in op, \
        "nonempty geometry must retain the original R-02 classifier"
    assert "(= (length journal) (length (cadr proof)))" in op, \
        "all geometry/header targets must be journaled before success"
    assert op.index("result (xcp-delete proof (cadr layers))") \
        < op.index("(xcp-revalidate-after-delete proof)") \
        < op.index("final (cp-undo-close owned nil nil)"), \
        "batch evidence must pass before the successful owned-Undo close"
    for token in ("(car result)", "(setq bad", "if bad", "rollback (cp-undo-close owned",
                  "xcp-proof-restored-p"):
        assert token in op, f"failed final batch validation must retain owned rollback: {token}"


INPUTS = (check_input_ui, check_key_registries, check_snapshot_retirement,
          check_encoding_and_balance)
LIVE = (check_role_veto_removed,)
FULL = (check_legacy_removed, check_shared_helpers, check_dispatch_and_safety,
        check_manifest_and_command, check_aux_cleanup_contracts,
        check_header_cleanup_contracts)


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
