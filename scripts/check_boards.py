#!/usr/bin/env python3
"""Static validation of every buildable board/project in the repository.

Checks the Zion carrier boards (kr260, kv260) and every migrated HDL project
under projects/<board>/<variant>/ without needing Vivado:

  - required project files and block-design script exist
  - every entry in ip.list names a usable directory under ip/
  - vendored custom-tria board parts and board_connections exist (exact case)
  - apply_board_connection interface names exist on the resolved BDF board(s)
  - local constraint files referenced by import_files exist and no orphan XDC
  - no VHDL source files remain in the RTL catalog

  - generated template projects under projects/<board>/<project>/ (project.meta)
    have the template files, metadata consistent with the board registry, and
    a valid ip.list

Exits non-zero if any board cannot be resolved.
"""

from __future__ import annotations

import re
import sys
import xml.etree.ElementTree as ET
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(Path(__file__).resolve().parent))
import board_registry  # noqa: E402

BOARD_PART_RE = re.compile(
    r"custom-tria:([A-Za-z0-9_]+):([A-Za-z0-9_]+):([0-9][0-9.]*)"
)
APPLY_IFACE_RE = re.compile(
    r'apply_board_connection\s+-board_interface\s+"([^"]+)"'
)


class BdfBoard:
    def __init__(self, path: Path, vendor: str, name: str, version: str) -> None:
        self.path = path
        self.vendor = vendor
        self.name = name
        self.version = version
        self.interfaces: set[str] = set()
        self.components: set[str] = set()

    def label(self) -> str:
        return f"{self.vendor}:{self.name}:{self.version}"


def check_zion() -> list[str]:
    errors: list[str] = []
    for name in (
        "bd/zion_bd.tcl",
        "constraints/kr260.xdc",
        "constraints/kv260.xdc",
        "constraints/pmod_common.xdc",
        "ip.list",
        "rtl/zion_gpio_sync.v",
        "rtl/zion_ctrl.v",
        "tb/zion_gpio_sync_tb.v",
        "tb/zion_ctrl_tb.v",
        "overlay/zion-overlay.dts",
    ):
        path = ROOT / "projects" / "zion" / name
        if not path.is_file():
            errors.append(f"zion: missing projects/zion/{name}")
    return errors


def load_bdf_parts() -> tuple[dict[tuple[str, str, str], BdfBoard], list[str]]:
    """Return (vendor, name, version) -> BdfBoard for the vendored board files."""
    parts: dict[tuple[str, str, str], BdfBoard] = {}
    errors: list[str] = []
    bdf = ROOT / "bdf"
    if not bdf.is_dir():
        errors.append("bdf: missing vendored board definition directory")
        return parts, errors
    for board_xml in sorted(bdf.glob("*/*/board.xml")):
        version = board_xml.parent.name
        try:
            root = ET.parse(board_xml).getroot()
        except (ET.ParseError, OSError) as exc:
            errors.append(f"bdf: cannot parse {board_xml.relative_to(ROOT)}: {exc}")
            continue
        vendor = root.attrib.get("vendor", "")
        name = root.attrib.get("name", "")
        if not vendor or not name:
            errors.append(f"bdf: {board_xml.relative_to(ROOT)} lacks board vendor/name")
            continue
        board = BdfBoard(board_xml, vendor, name, version)
        for comp in root.iter("component"):
            cname = comp.attrib.get("name", "")
            ctype = comp.attrib.get("type", "")
            if cname:
                board.components.add(cname)
            for iface in comp.findall(".//interface"):
                iname = iface.attrib.get("name", "")
                if not iname:
                    continue
                # Interfaces nested in a connector component are exposed to
                # Vivado as <connector>_<interface> (and sometimes bare).
                board.interfaces.add(iname)
                if cname and ctype == "connector":
                    board.interfaces.add(f"{cname}_{iname}")
        parts[(vendor, name, version)] = board
    return parts, errors


def check_bdf_references(
    text: str, label: str, bdf_parts: dict[tuple[str, str, str], BdfBoard]
) -> list[str]:
    errors: list[str] = []
    for name, connector, version in sorted(set(BOARD_PART_RE.findall(text))):
        key = ("custom-tria", name, version)
        board = bdf_parts.get(key)
        if board is None:
            errors.append(
                f"{label}: references missing BDF custom-tria:{name}:{connector}:{version}"
            )
            continue
        if connector != "part0" and connector not in board.components:
            errors.append(
                f"{label}: BDF {board.label()} has no component '{connector}'"
            )
    return errors


def resolve_project_boards(
    text: str, bdf_parts: dict[tuple[str, str, str], BdfBoard]
) -> tuple[list[BdfBoard], list[str]]:
    boards: list[BdfBoard] = []
    errors: list[str] = []
    for name, _connector, version in sorted(set(BOARD_PART_RE.findall(text))):
        board = bdf_parts.get(("custom-tria", name, version))
        if board is None:
            errors.append(
                f"project references missing BDF board part custom-tria:{name}:part0:{version}"
            )
            continue
        if board not in boards:
            boards.append(board)
    return boards, errors


def check_hdl_project(
    project_script: Path, bdf_parts: dict[tuple[str, str, str], BdfBoard]
) -> list[str]:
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
            ip_dir = ROOT / "ip" / line
            if not ip_dir.is_dir():
                errors.append(f"{board}/{variant}: ip.list references unknown IP '{line}'")
                continue
            has_component = (ip_dir / "component.xml").is_file()
            has_hdl = any(ip_dir.rglob("*.v")) or any(ip_dir.rglob("*.sv"))
            has_interfaces = any(ip_dir.glob("*.xml"))
            if not (has_component or has_hdl or has_interfaces):
                errors.append(
                    f"{board}/{variant}: ip.list entry '{line}' has no component.xml, HDL, or interface XML"
                )

    tcl_files = sorted(base.glob("*.tcl"))
    all_text = "\n".join(t.read_text(errors="ignore") for t in tcl_files)
    project_boards, board_errors = resolve_project_boards(
        (project_script.read_text(errors="ignore")), bdf_parts
    )
    errors.extend(f"{board}/{variant}: {e}" for e in board_errors)
    valid_ifaces: set[str] = set()
    for b in project_boards:
        valid_ifaces.update(b.interfaces)

    # Check concrete (non-Tcl-variable) local constraint files imported by Tcl.
    for tcl in tcl_files:
        text = tcl.read_text(errors="ignore")
        errors.extend(
            check_bdf_references(text, f"{board}/{variant}/{tcl.name}", bdf_parts)
        )
        if valid_ifaces:
            for iface in sorted(set(APPLY_IFACE_RE.findall(text))):
                if iface not in valid_ifaces:
                    errors.append(
                        f"{board}/{variant}/{tcl.name}: apply_board_connection "
                        f"references unknown interface '{iface}' on "
                        f"{', '.join(b.label() for b in project_boards)}"
                    )
        for line in text.splitlines():
            if line.lstrip().startswith("#"):
                continue
            if "import_files" not in line or "constrs_1" not in line:
                continue
            if "[" in line:
                continue
            for token in re.findall(
                r"(?:\$\{[^}]+\}|\$[A-Za-z_]\w*|[^\s{}\"'])+\.xdc", line
            ):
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
                    errors.append(
                        f"{board}/{variant}: {tcl.name} imports missing {token}"
                    )

    # Any project-local XDC should be referenced by at least one Tcl script.
    # Resolve the common ${board}/${project} variables before matching.
    resolved_text = (
        all_text.replace("${boards_folder}", "projects")
        .replace("$boards_folder", "projects")
        .replace("${board}", board)
        .replace("$board", board)
        .replace("${project}", variant)
        .replace("$project", variant)
    )
    for xdc in sorted(base.glob("*.xdc")):
        if xdc.name not in resolved_text:
            errors.append(
                f"{board}/{variant}: orphan XDC {xdc.name} is not referenced by any project Tcl"
            )
    return errors



def read_project_meta(path: Path) -> tuple[dict[str, str], list[str]]:
    meta: dict[str, str] = {}
    errors: list[str] = []
    for lineno, raw in enumerate(path.read_text(errors="ignore").splitlines(), 1):
        line = raw.strip()
        if not line or line.startswith("#"):
            continue
        if "=" not in line:
            errors.append(f"{path.relative_to(ROOT)}:{lineno}: malformed metadata line")
            continue
        key, value = line.split("=", 1)
        meta[key.strip()] = value.strip()
    return meta, errors


def check_template_project(
    project_script: Path, registry: dict[str, board_registry.Board]
) -> list[str]:
    errors: list[str] = []
    variant_dir = project_script.parent
    board = variant_dir.parent.name
    project = variant_dir.name
    label = f"{board}/{project}"
    for name in ("project.meta", "bd.tcl", "constraints.xdc", "ip.list", "create_project.tcl"):
        if not (variant_dir / name).is_file():
            errors.append(f"{label}: missing template file {name}")

    meta_path = variant_dir / "project.meta"
    if meta_path.is_file():
        meta, meta_errors = read_project_meta(meta_path)
        errors.extend(f"{label}: {e}" for e in meta_errors)
        for key in (
            "board", "project", "part", "family", "template",
            "board_part_kind", "bdf_repo", "som_patterns",
            "carrier_candidates", "connectors", "board_connections",
        ):
            if key not in meta:
                errors.append(f"{label}: project.meta missing '{key}'")
        if meta.get("board") and meta["board"] != board:
            errors.append(
                f"{label}: project.meta board='{meta['board']}' does not match path"
            )
        if meta.get("project") and meta["project"] != project:
            errors.append(
                f"{label}: project.meta project='{meta['project']}' does not match path"
            )
        reg_board = registry.get(board)
        if reg_board is None:
            errors.append(f"{label}: board '{board}' is not in the board registry")
        else:
            if meta.get("part") and meta["part"] != reg_board.part:
                errors.append(
                    f"{label}: project.meta part='{meta.get('part')}' does not match "
                    f"registry part '{reg_board.part}'"
                )
            if meta.get("family") and meta["family"] != reg_board.family:
                errors.append(
                    f"{label}: project.meta family='{meta.get('family')}' does not match "
                    f"registry family '{reg_board.family}'"
                )
            if reg_board.board_part and meta.get("board_part") != reg_board.board_part:
                errors.append(
                    f"{label}: project.meta board_part='{meta.get('board_part')}' does not "
                    f"match registry board_part '{reg_board.board_part}'"
                )
            if meta.get("board_part_kind") != reg_board.board_part_kind:
                errors.append(
                    f"{label}: project.meta board_part_kind differs from registry"
                )
            if meta.get("bdf_repo") != ("1" if reg_board.bdf_repo else "0"):
                errors.append(f"{label}: project.meta bdf_repo differs from registry")
            if meta.get("som_patterns", "").split() != reg_board.som_patterns:
                errors.append(f"{label}: project.meta som_patterns differs from registry")
            if meta.get("carrier_candidates", "").split() != reg_board.carrier_candidates:
                errors.append(
                    f"{label}: project.meta carrier_candidates differs from registry"
                )
            if meta.get("connectors", "").split() != reg_board.connectors:
                errors.append(f"{label}: project.meta connectors differs from registry")
            if meta.get("board_connections", "").split() != reg_board.board_connections:
                errors.append(
                    f"{label}: project.meta board_connections differs from registry"
                )

    bd = variant_dir / "bd.tcl"
    if bd.is_file() and "proc create_project_bd" not in bd.read_text(errors="ignore"):
        errors.append(f"{label}: bd.tcl does not define create_project_bd")

    ip_list = variant_dir / "ip.list"
    if ip_list.is_file():
        for raw in ip_list.read_text(errors="ignore").splitlines():
            line = raw.strip()
            if not line or line.startswith("#"):
                continue
            ip_dir = ROOT / "ip" / line
            if not ip_dir.is_dir():
                errors.append(f"{label}: ip.list references unknown IP '{line}'")
                continue
            if not (ip_dir / "src" / "reg_map.h").is_file():
                errors.append(
                    f"{label}: IP '{line}' has no firmware src/reg_map.h"
                )
    return errors

def main() -> int:
    errors = check_zion()
    bdf_parts, bdf_errors = load_bdf_parts()
    errors.extend(bdf_errors)

    projects = sorted(ROOT.glob("projects/*/*/create_project.tcl"))
    template_projects = [
        p for p in projects if (p.parent / "project.meta").is_file()
    ]
    hdl_projects = [
        p for p in projects if not (p.parent / "project.meta").is_file()
    ]
    if not hdl_projects:
        errors.append("no migrated HDL projects found under projects/*/*/")

    for script in hdl_projects:
        errors.extend(check_hdl_project(script, bdf_parts))

    try:
        registry = board_registry.load_boards()
    except ValueError as exc:
        errors.append(f"board registry: {exc}")
        registry = {}

    for script in template_projects:
        errors.extend(check_template_project(script, registry))

    # Every BDF board family used by a migrated project must be resolvable via
    # the shared board registry so the template flow can target it.
    for project in hdl_projects:
        board_name = project.parent.parent.name
        if board_name not in registry:
            errors.append(
                f"{board_name}: migrated board has no entry in the board registry"
            )

    vhdl = sorted(
        p
        for p in (ROOT / "ip").rglob("*")
        if p.is_file() and p.suffix.lower() in {".vhd", ".vhdl"}
    )
    for path in vhdl:
        errors.append(f"VHDL source still present: {path.relative_to(ROOT)}")

    if errors:
        for err in errors:
            print(f"ERROR: {err}", file=sys.stderr)
        return 1

    hdl_names = [f"{p.parent.parent.name}/{p.parent.name}" for p in hdl_projects]
    tpl_names = [f"{p.parent.parent.name}/{p.parent.name}" for p in template_projects]
    print(
        f"OK: zion (kr260 kv260) + {len(hdl_names)} HDL projects + "
        f"{len(tpl_names)} template projects + {len(registry)} registered boards + "
        f"{len(bdf_parts)} BDF parts valid"
    )
    for name in hdl_names:
        print(f"  - hdl {name}")
    for name in tpl_names:
        print(f"  - template {name}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
