#!/usr/bin/env python3
"""Cheap static checks for the Tcl/XDC in this repository.

Fallback for scripts/lint.tcl when a system Tcl shell is not installed (the
CI/dev containers only ship Vivado and Python). Mirrors the same checks:

  - a complete script: balanced braces, brackets and quotes
  - LF line endings and a trailing newline
  - no tab characters (XDCs are aligned with spaces only)

Exits non-zero on the first file that fails, listing every problem for it.
"""

from __future__ import annotations

import sys
from pathlib import Path


def is_complete_tcl(text: str) -> bool:
    """Approximate Tcl's `info complete`: balance braces/brackets/quotes.

    Braces are literal inside a braced word; brackets and quotes nest normally.
    Backslash escapes the next character in every context.
    """
    stack: list[str] = []  # "brace", "bracket", "quote"
    at_command_start = True
    i = 0
    n = len(text)

    while i < n:
        c = text[i]

        if c == "\\":
            i += 2
            continue

        top = stack[-1] if stack else None

        if top == "brace":
            if c == "{":
                stack.append("brace")
            elif c == "}":
                stack.pop()
            i += 1
            continue

        if top == "quote":
            if c == '"':
                stack.pop()
            elif c == "[":
                stack.append("bracket")
            elif c == "\n":
                at_command_start = True
            i += 1
            continue

        # Top-level or inside a bracketed command substitution.
        if c == "#" and at_command_start:
            # Comment runs to the end of the line.
            end = text.find("\n", i)
            i = n if end < 0 else end
            continue

        if c == "{":
            stack.append("brace")
            at_command_start = False
        elif c == "[":
            stack.append("bracket")
            at_command_start = False
        elif c == "]" and top == "bracket":
            stack.pop()
            at_command_start = False
        elif c == '"':
            stack.append("quote")
            at_command_start = False
        elif c == "\n" or c == ";":
            at_command_start = True
        elif c in " \t\r":
            pass
        else:
            at_command_start = False
        i += 1

    return not stack


def check_file(path: Path) -> list[str]:
    if not path.is_file():
        return ["no such file"]

    data = path.read_bytes()
    text = data.decode("utf-8", errors="surrogateescape")
    problems: list[str] = []

    if not is_complete_tcl(text):
        problems.append(
            "unbalanced braces/brackets/quotes (completeness check failed)"
        )
    if b"\r\n" in data:
        problems.append("CRLF line endings")
    if data and not data.endswith(b"\n"):
        problems.append("missing trailing newline")
    if b"\t" in data:
        problems.append("contains tab characters (indent with spaces)")
    return problems


def main(argv: list[str]) -> int:
    if not argv:
        print("usage: scripts/lint.py FILE...", file=sys.stderr)
        return 2

    failed = False
    for name in argv:
        problems = check_file(Path(name))
        if not problems:
            print(f"ok   {name}")
            continue
        print(f"FAIL {name}", file=sys.stderr)
        for problem in problems:
            print(f"       - {problem}", file=sys.stderr)
        failed = True
    return 1 if failed else 0


if __name__ == "__main__":
    raise SystemExit(main(sys.argv[1:]))
