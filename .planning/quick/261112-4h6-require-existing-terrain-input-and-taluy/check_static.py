#!/usr/bin/env python3
"""Text-only source format and balanced-LISP-delimiter checker."""

from pathlib import Path
import sys

BOM = b"\xef\xbb\xbf"


def check(path: Path) -> None:
    data = path.read_bytes()
    if data.count(BOM) != 1 or not data.startswith(BOM):
        raise ValueError("expected exactly one leading UTF-8 BOM")
    source = data[len(BOM):].decode("utf-8", errors="strict")
    if source.count("\n") != source.count("\r\n") or source.count("\r") != source.count("\r\n"):
        raise ValueError("expected CRLF-only line endings")

    depth = 0
    opens = []
    line = 1
    column = 0
    in_string = False
    in_comment = False
    escaped = False
    for char in source:
        if char == "\n":
            line += 1
            column = 0
        else:
            column += 1
        if in_comment:
            if char == "\n":
                in_comment = False
        elif in_string:
            if escaped:
                escaped = False
            elif char == "\\":
                escaped = True
            elif char == '"':
                in_string = False
        elif char == ";":
            in_comment = True
        elif char == '"':
            in_string = True
        elif char == "(":
            depth += 1
            opens.append((line, column))
        elif char == ")":
            depth -= 1
            if depth < 0:
                raise ValueError(f"unmatched ')' at line {line}, column {column}")
            opens.pop()

    if in_string:
        raise ValueError("unterminated string")
    if depth:
        locations = ", ".join(str(line_no) for line_no, _ in opens[-depth:])
        raise ValueError(f"unbalanced parentheses: {depth} unmatched '(' at lines {locations}")


def main() -> int:
    if len(sys.argv) < 2:
        print("usage: check_static.py FILE [FILE ...]", file=sys.stderr)
        return 2
    failed = False
    for name in sys.argv[1:]:
        path = Path(name)
        try:
            check(path)
            print(f"PASS {path}: UTF-8, one BOM, CRLF, balanced strings/comments/parentheses")
        except (OSError, UnicodeError, ValueError) as exc:
            failed = True
            print(f"FAIL {path}: {exc}", file=sys.stderr)
    return 1 if failed else 0


if __name__ == "__main__":
    raise SystemExit(main())
