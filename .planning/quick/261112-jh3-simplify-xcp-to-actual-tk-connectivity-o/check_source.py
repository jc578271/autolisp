"""Lexical source checks only. Does not load or emulate AutoCAD/AutoLISP."""
from pathlib import Path
import hashlib
import sys

path = Path(sys.argv[1] if len(sys.argv) > 1 else "src/actions/xoacongtrinhphu.lsp")
data = path.read_bytes()
bom = bytes.fromhex("efbbbf")
assert data.startswith(bom) and data.count(bom) == 1, "Expected one UTF-8 BOM"
assert b"\n" not in data.replace(b"\r\n", b"") and b"\r" not in data.replace(b"\r\n", b""), "Expected CRLF"
root, starts, spans = [], [], {}
stack = [root]
atom, mode, escaped, line = "", "code", False, 1
for char in data.decode("utf-8-sig") + "\n":
    if mode == "comment":
        if char == "\n":
            mode = "code"
    elif mode == "string":
        if escaped:
            escaped = False
        elif char == "\\":
            escaped = True
        elif char == '"':
            mode = "code"
    elif char.isspace() or char in '();"':
        if atom:
            stack[-1].append(atom.lower())
            atom = ""
        if char == ";":
            mode = "comment"
        elif char == '"':
            mode = "string"
            stack[-1].append(None)
        elif char == "(":
            node = []
            stack[-1].append(node)
            stack.append(node)
            starts.append(line)
        elif char == ")":
            assert len(stack) > 1, f"Extra close at line {line}"
            node = stack.pop()
            spans[id(node)] = (starts.pop(), line)
    else:
        atom += char
    if char == "\n":
        line += 1
assert len(stack) == 1 and mode != "string", f"Unclosed form/string: {starts}"
assert all(isinstance(node, list) and node and node[0] == "defun" for node in root), "Unexpected load-time form"
definitions = {node[1]: node for node in root}
assert len(definitions) == len(root), "Duplicate definition"


def nodes(value):
    if isinstance(value, list):
        yield value
        for child in value:
            yield from nodes(child)


for node in nodes(root):
    head = node[0] if node else None
    where = spans.get(id(node))
    if head == "if":
        assert len(node) in (3, 4), f"IF arity at {where}"
    elif head == "not":
        assert len(node) == 2, f"NOT arity at {where}"
    elif head == "setq":
        assert len(node) % 2 == 1, f"SETQ pairs at {where}"

expected = {"xcp-tk-evidence": 3, "xcp-components": 4, "xcp-preview": 8, "xcp-delete": 3}
for name, count in expected.items():
    arguments = definitions[name][2]
    assert len(arguments[:arguments.index("/")]) == count, name
assert [form[0] for form in definitions["xcp-tk-evidence"][3:]] == ["setq", "if", "foreach", "while", "if", "if"], "TK seal/return must be outside census loop"
assert definitions["xcp-body-owners"][-1] == "out", "Owner return must be outside its loop"
component_body = definitions["xcp-components"]
assert component_body[-1][:2] == ["if", "*cp-dap-why*"], "Component return must be outside classification loops"
classification = component_body[-2][2]
assert classification[0] == "progn" and len(classification) >= 25, "Classification phases unexpectedly nested"
assert definitions["h566-op-xoacongtrinhphu"][-1] == ["princ"], "Main restoration/report tail missing"
pending, seen, references = ["h566-op-xoacongtrinhphu"], set(), set()
while pending:
    name = pending.pop()
    if name in seen:
        continue
    seen.add(name)
    for node in nodes(definitions[name][3:]):
        for value in node:
            if isinstance(value, str):
                references.add(value.lstrip("'"))
    pending.extend((references & definitions.keys()) - seen)
obsolete = sorted(name for name in references if name.startswith(("xcp-station-", "xcp-header-", "xcp-registration-")) or name in {"xcp-survivor-zone", "cp-reg-marks", "cp-reg-recs"})
assert not obsolete, f"Obsolete active paths: {obsolete}"
for name in seen:
    for node in nodes(definitions[name][3:]):
        if node and isinstance(node[0], str) and node[0] in expected:
            assert len(node) - 1 == expected[node[0]], f"Call arity {node[0]} at {spans.get(id(node))}"
print("STATIC ONLY: BOM/CRLF, balance, control forms, loop/return scope, arities and active reachability passed")
print("SHA256", hashlib.sha256(data).hexdigest())
