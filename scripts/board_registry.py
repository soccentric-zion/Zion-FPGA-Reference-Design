#!/usr/bin/env python3
"""Board registry shared by the generic project tooling.

The repository targets two families of boards:

* the Kria K26 carrier boards (``kr260``, ``kv260``) whose board parts come from
  Vivado's Kria SOM board store, and
* the Avnet/Tria boards vendored under ``bdf/`` and already used by the migrated
  HDL reference projects under ``projects/<board>/<variant>/``.

This module turns both sources into one authoritative board list so that the
Makefile and the generic project script can create a project for any board with
any catalog IP, without hard-coding a board in every project script.
"""
from __future__ import annotations

import argparse
import json
import re
import sys
from dataclasses import dataclass, field, asdict
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent

PART_RE = re.compile(r"create_project\s+\S+\s+\S+\s+-part\s+([A-Za-z0-9_.-]+)")
BOARD_PART_RE = re.compile(r"set_property\s+board_part\s+([A-Za-z0-9_.:-]+)")
BOARD_CONN_RE = re.compile(
    r"set_property\s+board_connections\s+\{([^}]*)\}\s+\[current_project\]"
)

ZION_BOARDS = {
    "kr260": {
        "part": "xck26-sfvc784-2LV-c",
        "board_part_kind": "kria",
        "som_patterns": ["*:kr260_som:*", "*:k26c:*"],
        "carrier_candidates": ["kr260_carrier", "kr260_som"],
        "connectors": ["som240_1_connector", "som240_2_connector"],
        "family": "zynq_ultra_ps_e",
        "default_project": "zion",
    },
    "kv260": {
        "part": "xck26-sfvc784-2LV-c",
        "board_part_kind": "kria",
        "som_patterns": ["*:kv260_som:*", "*:k26c:*"],
        "carrier_candidates": ["kv260", "kv260_som", "kv260_carrier"],
        "connectors": ["som240_1_connector"],
        "family": "zynq_ultra_ps_e",
        "default_project": "zion",
    },
}


@dataclass
class Board:
    name: str
    part: str
    board_part: str = ""
    board_part_kind: str = "fixed"
    family: str = "zynq_ultra_ps_e"
    bdf_repo: bool = False
    default_project: str = "template"
    variants: list[str] = field(default_factory=list)
    som_patterns: list[str] = field(default_factory=list)
    carrier_candidates: list[str] = field(default_factory=list)
    connectors: list[str] = field(default_factory=list)
    board_connections: list[str] = field(default_factory=list)

    def to_dict(self) -> dict:
        return asdict(self)


def _family_for_part(part: str) -> str:
    p = part.lower()
    if p.startswith("xc7z"):
        return "processing_system7"
    if p.startswith(("xczu", "xck", "xazu", "xqzu")):
        return "zynq_ultra_ps_e"
    return "zynq_ultra_ps_e"


def _parse_variant(variant_dir: Path) -> tuple[str, str, list[str]]:
    part = ""
    board_part = ""
    board_connections: list[str] = []
    tcl_files = sorted(variant_dir.glob("*.tcl"))
    # Prefer create_project.tcl for the board part, then any project tcl.
    texts = [variant_dir / "create_project.tcl"] + [
        p for p in tcl_files if p.name != "create_project.tcl"
    ]
    for path in texts:
        if not path.is_file():
            continue
        text = path.read_text(errors="ignore")
        if not part:
            m = PART_RE.search(text)
            if m:
                part = m.group(1)
        if not board_part:
            m = BOARD_PART_RE.search(text)
            if m:
                board_part = m.group(1)
        if not board_connections:
            m = BOARD_CONN_RE.search(text)
            if m:
                board_connections = m.group(1).split()
    return part, board_part, board_connections


def load_boards() -> dict[str, Board]:
    boards: dict[str, Board] = {}

    for name, meta in ZION_BOARDS.items():
        boards[name] = Board(
            name=name,
            part=meta["part"],
            board_part="",
            board_part_kind=meta["board_part_kind"],
            family=meta["family"],
            bdf_repo=False,
            default_project=meta["default_project"],
            variants=["zion"],
            som_patterns=list(meta["som_patterns"]),
            carrier_candidates=list(meta["carrier_candidates"]),
            connectors=list(meta["connectors"]),
        )

    for create_project in sorted(ROOT.glob("projects/*/*/create_project.tcl")):
        variant_dir = create_project.parent
        board = variant_dir.parent.name
        variant = variant_dir.name
        if board == "zion" or board in boards and boards[board].default_project == "zion":
            # projects/zion is the Kria reference design, not a board directory.
            continue
        if (variant_dir / "project.meta").is_file():
            # Generated template project, not a migrated reference variant.
            continue
        part, board_part, board_connections = _parse_variant(variant_dir)
        if not part or not board_part:
            continue
        existing = boards.get(board)
        if existing is None:
            boards[board] = Board(
                name=board,
                part=part,
                board_part=board_part,
                board_part_kind="fixed",
                family=_family_for_part(part),
                bdf_repo=board_part.startswith("custom-tria:"),
                default_project="template",
                variants=[variant],
                board_connections=board_connections,
            )
        else:
            if existing.part != part or existing.board_part != board_part:
                raise ValueError(
                    f"board {board}: variant {variant} disagrees with earlier variants "
                    f"({part} / {board_part} vs {existing.part} / {existing.board_part})"
                )
            if not existing.board_connections and board_connections:
                existing.board_connections = board_connections
            if variant not in existing.variants:
                existing.variants.append(variant)

    for board in boards.values():
        board.variants.sort()
    return dict(sorted(boards.items()))


def list_ips() -> list[str]:
    ip_root = ROOT / "ip"
    return sorted(
        p.name
        for p in ip_root.iterdir()
        if p.is_dir() and (p / "src" / "reg_map.h").is_file()
    )


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("command", choices=["list", "json", "ips", "get"])
    parser.add_argument("--board", default="")
    args = parser.parse_args()

    boards = load_boards()
    if args.command == "json":
        print(json.dumps({k: v.to_dict() for k, v in boards.items()}, indent=2))
        return 0
    if args.command == "ips":
        for name in list_ips():
            print(name)
        return 0
    if args.command == "get":
        board = boards.get(args.board)
        if board is None:
            print(f"ERROR: unknown board '{args.board}'", file=sys.stderr)
            return 1
        for key, value in board.to_dict().items():
            if isinstance(value, list):
                value = " ".join(str(v) for v in value)
            print(f"{key}={value}")
        return 0

    print(f"Boards ({len(boards)}):")
    for board in boards.values():
        kind = "Kria SOM" if board.board_part_kind == "kria" else board.board_part
        variants = ",".join(board.variants) if board.variants else "-"
        print(
            f"  {board.name:16} {board.part:28} {kind:42} "
            f"family={board.family:20} projects={variants}"
        )
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
