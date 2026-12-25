#!/usr/bin/env python3
"""Create and update template projects for any board and any catalog IP.

Commands:
  new-project --board B --project P [--ips "a b"] [--force]
  add-ip      (--board B --project P | --project-dir DIR) --ips "a b" [--remove]
  list-ips
  check-board --board B
"""
from __future__ import annotations

import argparse
import re
import shutil
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
TEMPLATE_DIR = ROOT / "templates" / "project"
IP_ROOT = ROOT / "ip"
PROJECTS_ROOT = ROOT / "projects"
NAME_RE = re.compile(r"^[A-Za-z0-9][A-Za-z0-9_.-]*$")
META_FIELDS = (
    "board",
    "project",
    "part",
    "board_part",
    "board_part_kind",
    "family",
    "bdf_repo",
    "template",
    "som_patterns",
    "carrier_candidates",
    "connectors",
    "board_connections",
)

sys.path.insert(0, str(Path(__file__).resolve().parent))
import board_registry  # noqa: E402


def die(msg: str) -> "NoReturn":  # type: ignore[name-defined]
    print(f"ERROR: {msg}", file=sys.stderr)
    raise SystemExit(1)


def parse_ips(raw: str) -> list[str]:
    names: list[str] = []
    for token in re.split(r"[\s,]+", raw.strip()):
        if not token or token in names:
            continue
        if not (IP_ROOT / token).is_dir():
            die(f"unknown IP '{token}' (run 'make ip-list' to list the catalog)")
        if not (IP_ROOT / token / "src" / "reg_map.h").is_file():
            die(f"IP '{token}' has no firmware src/reg_map.h; run 'make ip-check'")
        names.append(token)
    return names


CUSTOM_IFACE_XML_RE = re.compile(
    r'(?:spirit:)?vendor="custom\.com"\s+(?:spirit:)?library="interface"'
    r'|(?:spirit:)?library="interface"\s+(?:spirit:)?vendor="custom\.com"'
)


def needs_interfaces(names: list[str]) -> bool:
    for name in names:
        if name == "interfaces":
            continue
        comp = IP_ROOT / name / "component.xml"
        if comp.is_file() and CUSTOM_IFACE_XML_RE.search(comp.read_text(errors="ignore")):
            return True
        tcl = IP_ROOT / name / f"{name}.tcl"
        if tcl.is_file() and "custom.com:interface:" in tcl.read_text(errors="ignore"):
            return True
    return False


def ip_list_header(project: str) -> str:
    return (
        f"# IP catalog entries used by the {project} project (one directory name per line).\n"
        "# Only these directories under ip/ are added to the Vivado project.\n"
        "# Managed by: make add-ip BOARD=<board> PROJECT=<project> IPS=\"...\"\n"
    )


def read_ip_list(path: Path) -> list[str]:
    if not path.is_file():
        return []
    names: list[str] = []
    for raw in path.read_text(errors="ignore").splitlines():
        line = raw.strip()
        if not line or line.startswith("#") or line in names:
            continue
        names.append(line)
    return names


def write_ip_list(path: Path, project: str, names: list[str]) -> None:
    lines = [ip_list_header(project).rstrip("\n")]
    if names:
        lines.extend(names)
    path.write_text("\n".join(lines) + "\n")


def ensure_interfaces(names: list[str]) -> list[str]:
    if needs_interfaces(names) and (IP_ROOT / "interfaces").is_dir():
        if "interfaces" not in names:
            names.append("interfaces")
    return names


def template_text(name: str, values: dict[str, str]) -> str:
    path = TEMPLATE_DIR / name
    if not path.is_file():
        die(f"missing project template file {path.relative_to(ROOT)}")
    text = path.read_text()
    for key, value in values.items():
        text = text.replace("@" + key + "@", value)
    return text


def meta_text(board: board_registry.Board, project: str) -> str:
    values = {
        "BOARD": board.name,
        "PROJECT": project,
        "PART": board.part,
        "BOARD_PART": board.board_part,
        "BOARD_PART_KIND": board.board_part_kind,
        "FAMILY": board.family,
        "BDF_REPO": "1" if board.bdf_repo else "0",
        "SOM_PATTERNS": " ".join(board.som_patterns),
        "CARRIER_CANDIDATES": " ".join(board.carrier_candidates),
        "CONNECTORS": " ".join(board.connectors),
        "BOARD_CONNECTIONS": " ".join(board.board_connections),
    }
    return template_text("project.meta", values)


def cmd_new_project(args: argparse.Namespace) -> int:
    boards = board_registry.load_boards()
    board = boards.get(args.board)
    if board is None:
        die(
            f"unknown board '{args.board}'; valid boards: {', '.join(boards)}"
        )
    if not NAME_RE.match(args.project) or args.project in {".", ".."}:
        die(
            f"invalid project name '{args.project}' (use letters, digits, '_', '-', '.')"
        )
    project_dir = PROJECTS_ROOT / board.name / args.project
    if project_dir.exists():
        is_generated_template = (project_dir / "project.meta").is_file()
        if not args.force:
            die(
                f"project already exists: {project_dir.relative_to(ROOT)} "
                "(use FORCE=1/--force to overwrite template files)"
            )
        if not is_generated_template:
            die(
                f"refusing to overwrite non-template project {project_dir.relative_to(ROOT)} "
                "with --force; update its ip.list with 'make add-ip' instead"
            )
    ips = ensure_interfaces(parse_ips(args.ips))
    project_dir.mkdir(parents=True, exist_ok=True)

    values = {
        "BOARD": board.name,
        "PROJECT": args.project,
        "PART": board.part,
        "BOARD_PART": board.board_part,
        "FAMILY": board.family,
        "DESIGN_NAME": f"{board.name}_{args.project}",
    }
    (project_dir / "project.meta").write_text(meta_text(board, args.project))
    (project_dir / "bd.tcl").write_text(template_text("bd.tcl", values))
    (project_dir / "constraints.xdc").write_text(template_text("constraints.xdc", values))
    (project_dir / "create_project.tcl").write_text(template_text("create_project.tcl", values))
    (project_dir / "README.md").write_text(template_text("README.md", values))
    ip_list_text = template_text("ip.list", values)
    if ips:
        ip_list_text = ip_list_text.rstrip("\n") + "\n" + "\n".join(ips) + "\n"
    (project_dir / "ip.list").write_text(ip_list_text)
    print(f"INFO: created template project {project_dir.relative_to(ROOT)}")
    print(f"INFO: board={board.name} part={board.part} family={board.family}")
    if ips:
        print(f"INFO: ip.list: {' '.join(ips)}")
    print(
        "INFO: next: make project BOARD={} PROJECT={} / make add-ip ... / make ship ...".format(
            board.name, args.project
        )
    )
    return 0


def resolve_project_dir(args: argparse.Namespace) -> tuple[Path, str]:
    if args.project_dir:
        project_dir = Path(args.project_dir)
        if not project_dir.is_absolute():
            project_dir = ROOT / project_dir
        if not project_dir.is_dir():
            die(f"project directory not found: {args.project_dir}")
        return project_dir, project_dir.name
    if not args.board or not args.project:
        die("set --board and --project (or --project-dir)")
    boards = board_registry.load_boards()
    if args.board not in boards:
        die(f"unknown board '{args.board}'")
    if args.board in {"kr260", "kv260"} and args.project == "zion":
        return ROOT / "projects" / "zion", "zion"
    project_dir = PROJECTS_ROOT / args.board / args.project
    if not project_dir.is_dir():
        die(
            f"project not found: {project_dir.relative_to(ROOT)} "
            "(create it first with 'make new-project ...' or 'make project ...')"
        )
    return project_dir, args.project


def cmd_add_ip(args: argparse.Namespace) -> int:
    project_dir, project = resolve_project_dir(args)
    ip_list = project_dir / "ip.list"
    names = read_ip_list(ip_list)
    requested = parse_ips(args.ips)
    if not requested:
        die("no IP names given (set IP=... or IPS=\"...\")")
    if args.remove:
        removed = [n for n in requested if n in names]
        names = [n for n in names if n not in requested]
        if "interfaces" in names and not needs_interfaces(names):
            names.remove("interfaces")
        write_ip_list(ip_list, project, names)
        print(
            f"INFO: removed from {ip_list.relative_to(ROOT)}: "
            + (" ".join(removed) if removed else "(none present)")
        )
        return 0
    added = [n for n in requested if n not in names]
    names.extend(added)
    names = ensure_interfaces(names)
    write_ip_list(ip_list, project, names)
    print(
        f"INFO: {ip_list.relative_to(ROOT)}: added "
        + (" ".join(added) if added else "(all already present)")
    )
    print(f"INFO: selected IP: {' '.join(names) if names else '(none)'}")
    return 0


def cmd_list_ips(args: argparse.Namespace) -> int:
    for name in board_registry.list_ips():
        print(name)
    return 0


def cmd_check_board(args: argparse.Namespace) -> int:
    boards = board_registry.load_boards()
    if args.board not in boards:
        die(f"unknown board '{args.board}'; run 'make boards' to list them")
    return 0


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    sub = parser.add_subparsers(dest="command", required=True)

    p_new = sub.add_parser("new-project")
    p_new.add_argument("--board", required=True)
    p_new.add_argument("--project", default="template")
    p_new.add_argument("--ips", default="")
    p_new.add_argument("--force", action="store_true")
    p_new.set_defaults(func=cmd_new_project)

    p_add = sub.add_parser("add-ip")
    p_add.add_argument("--board", default="")
    p_add.add_argument("--project", default="")
    p_add.add_argument("--project-dir", default="")
    p_add.add_argument("--ips", default="")
    p_add.add_argument("--remove", action="store_true")
    p_add.set_defaults(func=cmd_add_ip)

    p_list = sub.add_parser("list-ips")
    p_list.set_defaults(func=cmd_list_ips)

    p_check = sub.add_parser("check-board")
    p_check.add_argument("--board", required=True)
    p_check.set_defaults(func=cmd_check_board)

    args = parser.parse_args()
    return args.func(args)


if __name__ == "__main__":
    raise SystemExit(main())
