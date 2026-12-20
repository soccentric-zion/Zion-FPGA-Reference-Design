#!/usr/bin/env python3
"""Static validation of every buildable board/project in the repository.

Checks the Zion carrier boards (kr260, kv260) and every migrated HDL project
under projects/<board>/<variant>/ without needing Vivado:

  - required project files and block-design script exist
  - every entry in ip.list names a real directory under ip/
  - local constraint files referenced by import_files exist
  - no VHDL source files remain in the RTL catalog

Exits non-zero if any board cannot be resolved.
"""

from __future__ import annotations

import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent


def check_zion() -> list[str]:
    errors: list[str] = []
    for name in ("bd/zion_bd.tcl", "constraints/kr260.xdc", "constraints/kv260.xdc",
                 "constraints/pmod_common.xdc", "ip.list"):
        path = ROOT / "projects" / "zion" / name
        if not path.is_file():
            errors.append(f"zion: missing projects/zion/{name}")
    return errors


def check_hdl_project(project_script: Path) -> list[str]:
    errors: list[str] = []
    board = project_script.parent.parent.name
    variant = project_script.parent.name
    base = project_script.parent

    for name in ("create_project.tcl", f"{board}_{variant}.tcl", "ip.list"):
        if not (base / name).is_file():
            errors.append(f"{board}/{variant}: missing {name}")

    ip_list = base / "ip.list"
    if ip_list.is_file():
        for raw in ip_list.read_text().splitlines():
            line = raw.strip()
            if not line or line.startswith("#"):
                continue
            if not (ROOT / "ip" / line).is_dir():
                errors.append(f"{board}/{variant}: ip.list references unknown IP '{line}'")

    # Check concrete (non-Tcl-variable) local constraint files imported by Tcl.
    for tcl in sorted(base.glob("*.tcl")):
        text = tcl.read_text(errors="ignore")
        for line in text.splitlines():
            if line.lstrip().startswith("#"):
                continue
            if "import_files" not in line or "constrs_1" not in line:
                continue
            if "[" in line:
                continue
            for token in re.findall(r"(?:\$\{[^}]+\}|\$[A-Za-z_]\w*|[^\s{}\"'])+\.xdc", line):
                resolved = token
                resolved = resolved.replace("${boards_folder}", "projects")
                resolved = resolved.replace("$boards_folder", "projects")
                resolved = resolved.replace("${board}", board)
                resolved = resolved.replace("$board", board)
                resolved = resolved.replace("${project}", variant)
                resolved = resolved.replace("$project", variant)
                if "$" in resolved or "[" in resolved or resolved.startswith("/"):
                    continue
                candidate = Path(resolved)
                if not candidate.is_absolute():
                    candidate = ROOT / candidate
                if not candidate.is_file():
                    errors.append(f"{board}/{variant}: {tcl.name} imports missing {token}")
    return errors


def main() -> int:
    errors = check_zion()

    projects = sorted(ROOT.glob("projects/*/*/create_project.tcl"))
    if not projects:
        errors.append("no migrated HDL projects found under projects/*/*/")

    for script in projects:
        errors.extend(check_hdl_project(script))

    vhdl = sorted(p for p in (ROOT / "ip").rglob("*")
                  if p.is_file() and p.suffix.lower() in {".vhd", ".vhdl"})
    for path in vhdl:
        errors.append(f"VHDL source still present: {path.relative_to(ROOT)}")

    if errors:
        for err in errors:
            print(f"ERROR: {err}", file=sys.stderr)
        return 1

    names = [f"{p.parent.parent.name}/{p.parent.name}" for p in projects]
    print(f"OK: zion (kr260 kv260) + {len(names)} HDL projects valid")
    for name in names:
        print(f"  - {name}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
