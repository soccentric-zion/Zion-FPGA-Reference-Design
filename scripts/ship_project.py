#!/usr/bin/env python3
"""Stage a project release: bitstream/XSA + firmware C drivers + manifest.

Usage:
  scripts/ship_project.py --board kr260 --project zion
  scripts/ship_project.py --board u96v2_sbc --project template [--require-artifacts]

Output:
  build/release/<board>/                 (Zion project, firmware contract names)
  build/release/<board>/<project>/       (any other template project)

The staged directory contains the built artifacts when present, the reference
device-tree overlay (Zion) or project overlays, the C firmware driver sources
for every IP listed in the project's ip.list under firmware/ip/<ip>/, a
manifest.txt and SHA256SUMS.
"""
from __future__ import annotations

import argparse
import hashlib
import re
import shutil
import subprocess
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(Path(__file__).resolve().parent))
import board_registry  # noqa: E402


def die(msg: str) -> "NoReturn":  # type: ignore[name-defined]
    print(f"ERROR: {msg}", file=sys.stderr)
    raise SystemExit(1)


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


def git_revision() -> str:
    try:
        return subprocess.check_output(
            ["git", "-C", str(ROOT), "rev-parse", "HEAD"],
            stderr=subprocess.DEVNULL,
            text=True,
        ).strip()
    except (OSError, subprocess.CalledProcessError):
        return "unknown"


def copy_if_exists(src: Path, dst: Path) -> bool:
    if not src.is_file():
        return False
    dst.parent.mkdir(parents=True, exist_ok=True)
    shutil.copy2(src, dst)
    return True


def compile_overlay(dts: Path, dtbo: Path) -> bool:
    dtc = shutil.which("dtc")
    if dtc is None:
        print(f"WARNING: dtc not installed; keeping {dts.name} uncompiled", file=sys.stderr)
        return False
    proc = subprocess.run(
        [dtc, "-@", "-I", "dts", "-O", "dtb", "-o", str(dtbo), str(dts)],
        capture_output=True,
        text=True,
    )
    if proc.returncode != 0:
        print(f"WARNING: dtc failed to compile {dts.name}: {proc.stderr.strip()}", file=sys.stderr)
        if dtbo.exists():
            dtbo.unlink()
        return False
    return True


def stage_firmware(project_dir: Path, out_dir: Path, ips: list[str]) -> list[str]:
    staged: list[str] = []
    fw_root = out_dir / "firmware"
    if fw_root.exists():
        shutil.rmtree(fw_root)
    fw_root.mkdir(parents=True)
    for name in ips:
        src = ROOT / "ip" / name / "src"
        if not src.is_dir():
            die(f"IP '{name}' has no src/ directory (run 'make ip-check')")
        dest = fw_root / "ip" / name
        dest.mkdir(parents=True, exist_ok=True)
        copied: list[str] = []
        for item in sorted(src.iterdir()):
            if item.is_file() and item.suffix in {".c", ".h"}:
                shutil.copy2(item, dest / item.name)
                copied.append(item.name)
        if "reg_map.h" not in copied:
            die(f"IP '{name}' firmware source is missing reg_map.h")
        if not any(f.endswith(".c") for f in copied):
            die(f"IP '{name}' firmware source is missing a .c file")
        staged.append(f"firmware/ip/{name}: {','.join(copied)}")
    (fw_root / "ip.list").write_text(
        "# IP firmware sources included in this release\n"
        + "".join(f"{name}\n" for name in ips)
    )
    (fw_root / "README.md").write_text(
        "# Firmware IP drivers\n\n"
        "Each directory under `ip/<name>/` is the self-contained C99 firmware driver\n"
        "for that catalog core (`reg_map.h` plus `<sanitized>.h`/`<sanitized>.c`;\n"
        "for example `pwm_w_int.h` and `xilinx_com_user_alpha_control_1_0.h`). Copy\n"
        "the needed directories into the RPU/APU application and include them with `-I`.\n"
        "On the RPU pass the PL physical base address to `zion_<core>_init()`; on the\n"
        "APU pass the `mmap()`/UIO virtual address for the same register block.\n"
    )
    return staged


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--board", required=True)
    parser.add_argument("--project", default="")
    parser.add_argument("--require-artifacts", action="store_true")
    args = parser.parse_args()

    boards = board_registry.load_boards()
    board = args.board.lower()
    if board not in boards:
        die(f"unknown board '{board}'; run 'make boards'")
    project = args.project or ("zion" if board in {"kr260", "kv260"} else "template")

    is_zion = project == "zion" and board in {"kr260", "kv260"}
    if is_zion:
        project_dir = ROOT / "projects" / "zion"
        if not project_dir.is_dir():
            die("projects/zion not found")
        build_dir = ROOT / "build" / board
        out_dir = ROOT / "build" / "release" / board
        artifacts = {
            "zion.bit": build_dir / f"zion_{board}.bit",
            "zion.bit.bin": build_dir / f"zion_{board}.bit.bin",
            "zion.xsa": build_dir / f"zion_{board}.xsa",
        }
    else:
        project_dir = ROOT / "projects" / board / project
        if (project_dir / "project.meta").is_file():
            design = re.sub(r"[^A-Za-z0-9_]", "_", f"{board}_{project}")
            build_dir = ROOT / "build" / board / project
            out_dir = ROOT / "build" / "release" / board / project
            artifacts = {
                f"{design}.bit": build_dir / f"{design}.bit",
                f"{design}.bit.bin": build_dir / f"{design}.bit.bin",
                f"{design}.xsa": build_dir / f"{design}.xsa",
            }
        elif (project_dir / "create_project.tcl").is_file():
            # Migrated HDL reference project under projects/<board>/<variant>/.
            design = f"{board}_{project}"
            build_dir = ROOT / "build" / "hdl" / design
            out_dir = ROOT / "build" / "release" / board / project
            artifacts = {}
            xsa = build_dir / f"{design}.xsa"
            if xsa.is_file():
                artifacts[f"{design}.xsa"] = xsa
            for bit in sorted(build_dir.glob(f"{design}*.bit")):
                artifacts[bit.name] = bit
            for run_bit in sorted(
                (build_dir / f"{design}.runs" / "impl_1").glob("*.bit")
            ):
                artifacts[f"{design}.bit"] = run_bit
                break
        else:
            die(
                f"project not found: {project_dir.relative_to(ROOT)} "
                "(create it with 'make new-project ...' or 'make project ...')"
            )

    ips = read_ip_list(project_dir / "ip.list")
    valid_ips = set(board_registry.list_ips())
    for ip_name in ips:
        if ip_name not in valid_ips or "/" in ip_name or "\\" in ip_name or ip_name in {".", ".."}:
            die(f"{project_dir.relative_to(ROOT)}/ip.list references invalid IP '{ip_name}'")
    if out_dir.exists():
        shutil.rmtree(out_dir)
    out_dir.mkdir(parents=True)

    staged_artifacts: list[str] = []
    for name, src in artifacts.items():
        if copy_if_exists(src, out_dir / name):
            staged_artifacts.append(name)
    if not staged_artifacts:
        expected = ", ".join(str(v) for v in artifacts.values()) or "any bitstream/XSA"
        msg = f"no build artifacts found under {build_dir} (expected {expected})"
        if args.require_artifacts:
            die(msg + "; build first with 'make bitstream ...'")
        print("WARNING: " + msg + "; staging firmware-only release", file=sys.stderr)

    # Device-tree overlays.
    if is_zion:
        overlay = ROOT / "projects" / "zion" / "overlay" / "zion-overlay.dts"
        if overlay.is_file():
            shutil.copy2(overlay, out_dir / "zion-overlay.dts")
            compile_overlay(out_dir / "zion-overlay.dts", out_dir / "zion.dtbo")
    else:
        overlays = sorted(
            (project_dir / "overlay").glob("*.dts")
            if (project_dir / "overlay").is_dir() else []
        )
        for dts in overlays:
            dst = out_dir / dts.name
            shutil.copy2(dts, dst)
            compile_overlay(dst, dst.with_suffix(".dtbo"))

    firmware_files = stage_firmware(project_dir, out_dir, ips)
    shutil.copy2(project_dir / "ip.list", out_dir / "ip.list")

    meta = boards[board]
    manifest = out_dir / "manifest.txt"

    def pick(names: list[str], suffix: str) -> str:
        for name in sorted(names):
            if name.endswith(suffix):
                return name
        return ""

    staged_overlays = [
        p.name for p in sorted(out_dir.iterdir()) if p.is_file() and p.suffix == ".dtbo"
    ]
    firmware_artifact = pick(staged_artifacts, ".bit.bin")
    xsa_artifact = pick(staged_artifacts, ".xsa")
    overlay_artifact = (
        "zion.dtbo"
        if (out_dir / "zion.dtbo").is_file()
        else (staged_overlays[0] if staged_overlays else "")
    )
    lines = [
        f"board={board}",
        f"project={project}",
        f"part={meta.part}",
        f"board_part={meta.board_part or 'kria_som'}",
        f"family={meta.family}",
        f"revision={git_revision()}",
        f"firmware={firmware_artifact}",
        f"overlay={overlay_artifact}",
        f"xsa={xsa_artifact}",
        f"artifacts={' '.join(sorted(staged_artifacts)) if staged_artifacts else 'none'}",
        f"ip_count={len(ips)}",
        f"ips={' '.join(ips)}",
        "firmware_manifest:",
    ]
    if firmware_files:
        lines.extend(f"  {item}" for item in firmware_files)
    manifest.write_text("\n".join(lines) + "\n")

    sums: list[str] = []
    for path in sorted(p for p in out_dir.rglob("*") if p.is_file() and p.name != "SHA256SUMS"):
        digest = hashlib.sha256(path.read_bytes()).hexdigest()
        sums.append(f"{digest}  {path.relative_to(out_dir).as_posix()}")
    (out_dir / "SHA256SUMS").write_text("\n".join(sums) + "\n")

    print(f"INFO: staged {board}/{project} in {out_dir.relative_to(ROOT)}")
    for path in sorted(out_dir.rglob("*")):
        if path.is_file():
            print(f"  {path.relative_to(out_dir).as_posix()}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
