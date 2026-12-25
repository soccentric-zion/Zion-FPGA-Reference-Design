#!/usr/bin/env python3
"""Static validation of the reusable IP catalog under ip/.

Checks without needing Vivado:

  - every local file referenced by ip/*/component.xml exists
  - every packaging Tcl file_list source exists and its top module matches a
    module/entity declared in those sources (when determinable)
  - every logo/file path referenced by packaging Tcl exists
  - duplicate module/package declarations across catalog HDL files
  - every directory listed in the ip/README.md catalog table exists
  - every core has src/reg_map.h, a C header and a C source file
  - every C driver compiles cleanly with a host C99 compiler when available

Exits non-zero if any check fails.
"""

from __future__ import annotations

import re
import shutil
import subprocess
import sys
import tempfile
import xml.etree.ElementTree as ET
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
IP_ROOT = ROOT / "ip"
SPIRIT_NS = {"spirit": "http://www.spiritconsortium.org/XMLSchema/SPIRIT/1685-2009"}
URL_RE = re.compile(r"^[A-Za-z][A-Za-z0-9+.-]*://")


def strip_hdl_comments(text: str) -> str:
    """Remove // and /* */ comments for simple declaration scanning."""
    text = re.sub(r"/\*.*?\*/", "", text, flags=re.S)
    return re.sub(r"//[^\n]*", "", text)


def hdl_declarations(ip_dir: Path, kinds: tuple[str, ...]) -> set[str]:
    names: set[str] = set()
    pattern = re.compile(
        r"^\s*(?:" + "|".join(kinds) + r")\s+"
        r"(?:(?:automatic|static)\s+)?([A-Za-z_]\w*)\b",
        re.M,
    )
    for path in sorted(ip_dir.rglob("*")):
        if not path.is_file() or path.suffix.lower() not in {".v", ".sv"}:
            continue
        try:
            text = path.read_text(errors="ignore")
        except OSError:
            continue
        names.update(pattern.findall(strip_hdl_comments(text)))
    return names


def check_component(component: Path) -> list[str]:
    errors: list[str] = []
    label = str(component.relative_to(ROOT))
    try:
        root = ET.parse(component).getroot()
    except (ET.ParseError, OSError) as exc:
        return [f"{label}: cannot parse: {exc}"]

    for node in root.findall(".//spirit:fileSet/spirit:file/spirit:name", SPIRIT_NS):
        ref = (node.text or "").strip()
        if not ref or URL_RE.match(ref):
            continue
        if not (component.parent / ref).is_file():
            errors.append(f"{label}: referenced file missing: {ref}")

    models = {
        (node.text or "").strip()
        for node in root.findall(
            ".//spirit:model/spirit:views/spirit:view/spirit:modelName", SPIRIT_NS
        )
        if (node.text or "").strip()
    }
    if models:
        modules = hdl_declarations(component.parent, ("module", "entity"))
        if modules:
            for model in sorted(models):
                if model not in modules:
                    errors.append(
                        f"{label}: modelName '{model}' does not match a "
                        "module/entity in package HDL"
                    )
    try:
        component_text = component.read_text(errors="ignore")
    except OSError:
        component_text = ""
    if "<xilinx:supportedFamilies>" not in component_text:
        errors.append(f"{label}: missing xilinx:supportedFamilies declaration")
    elif ">zynquplus<" not in component_text:
        errors.append(
            f"{label}: supportedFamilies does not include zynquplus "
            "(required for Kria/UltraScale+ boards)"
        )
    if ">ZYNQUPLUS<" in component_text:
        errors.append(f"{label}: use lowercase 'zynquplus' family name, not ZYNQUPLUS")
    return errors


def check_packaging_tcl(tcl: Path) -> list[str]:
    errors: list[str] = []
    label = str(tcl.relative_to(ROOT))
    core_dir = tcl.parent
    core_name = core_dir.name
    text = tcl.read_text(errors="ignore")

    list_match = re.search(r"set\s+file_list\s+\[list\b(.*?)\]", text, re.S)
    if list_match is None:
        return [f"{label}: cannot find file_list"]

    body = list_match.group(1)
    file_list = re.findall(r'"([^"]+)"', body)
    if not file_list:
        file_list = [tok.strip("{}") for tok in body.split() if tok.strip("{}")]

    existing_sources: list[Path] = []
    for src in file_list:
        if "$" in src or "[" in src:
            continue
        source = core_dir / src
        if source.is_file():
            existing_sources.append(source)
        else:
            errors.append(f"{label}: file_list source missing: {src}")

    top = None
    top_match = re.search(
        r'set_property\s+(?:"top"|\{top\}|top)\s+'
        r'(?:"([^"]+)"|\{([^}]+)\}|([^\s]+))',
        text,
    )
    if top_match:
        top = next((group for group in top_match.groups() if group is not None), "")
        top = top.replace("${ip_name}", core_name).replace("$ip_name", core_name)
        top = top.replace("${core_name}", core_name).replace("$core_name", core_name)

    if top and "$" not in top and "[" not in top and existing_sources:
        modules: set[str] = set()
        pattern = re.compile(
            r"^\s*(?:module|entity)\s+(?:(?:automatic|static)\s+)?([A-Za-z_]\w*)\b",
            re.M,
        )
        for source in existing_sources:
            if source.suffix.lower() not in {".v", ".sv", ".vhd", ".vhdl"}:
                continue
            text_source = source.read_text(errors="ignore")
            modules.update(pattern.findall(strip_hdl_comments(text_source)))
        if modules and top not in modules:
            errors.append(
                f"{label}: top module '{top}' not declared in file_list sources"
            )

    file_refs: set[str] = set(re.findall(r"\bmisc/[A-Za-z0-9_./-]+", text))
    for match in re.finditer(r"ipx::(?:add_file|get_files)\s+([^\s\]]+)", text):
        ref = match.group(1).strip("{}\"")
        if ref and "$" not in ref and "[" not in ref:
            file_refs.add(ref)
    for ref in sorted(file_refs):
        if not (core_dir / ref).is_file():
            errors.append(f"{label}: referenced file missing: {ref}")
    if "supported_families" in text and "ZYNQUPLUS" not in text:
        errors.append(
            f"{label}: supported_families does not include ZYNQUPLUS "
            "(required for Kria/UltraScale+ boards)"
        )
    return errors



def check_c_driver(core_dir: Path) -> tuple[list[str], int, list[Path]]:
    """Validate the firmware C driver under ip/<core>/src/."""
    errors: list[str] = []
    label = str(core_dir.relative_to(ROOT))
    src = core_dir / "src"
    if not src.is_dir():
        return [f"{label}: missing src/ directory for firmware drivers"], 0, []

    reg_map = src / "reg_map.h"
    if not reg_map.is_file():
        errors.append(f"{label}: missing src/reg_map.h")
    headers = sorted(
        p for p in src.glob("*.h") if p.name != "reg_map.h"
    )
    sources = sorted(src.glob("*.c"))
    if not headers:
        errors.append(f"{label}: src/ has no driver header (.h) besides reg_map.h")
    if not sources:
        errors.append(f"{label}: src/ has no driver source (.c)")

    # Each source should be able to include its own directory headers.
    if sources:
        cc = shutil.which("cc") or shutil.which("gcc") or shutil.which("clang")
        if cc is None:
            print(
                "WARNING: no C compiler found; skipping driver syntax/compile check",
                file=sys.stderr,
            )
        else:
            for source in sources:
                with tempfile.TemporaryDirectory(prefix="zion-ip-cc-") as tmp:
                    obj = Path(tmp) / (source.stem + ".o")
                    proc = subprocess.run(
                        [
                            cc,
                            "-std=c11",
                            "-Wall",
                            "-Wextra",
                            "-Werror",
                            "-I",
                            str(src),
                            "-c",
                            str(source),
                            "-o",
                            str(obj),
                        ],
                        capture_output=True,
                        text=True,
                    )
                    if proc.returncode != 0:
                        detail = (proc.stderr or proc.stdout).strip().splitlines()
                        first = detail[0] if detail else "compiler failed"
                        errors.append(
                            f"{label}/{source.name}: C driver compile failed: {first}"
                        )
    return errors, len(sources), headers

def check_duplicate_declarations() -> tuple[list[str], int]:
    declarations: dict[str, list[Path]] = {}
    pattern = re.compile(
        r"^\s*(?:module|package)\s+(?:(?:automatic|static)\s+)?([A-Za-z_]\w*)\b",
        re.M,
    )
    for path in sorted(IP_ROOT.rglob("*")):
        if not path.is_file() or path.suffix.lower() not in {".v", ".sv"}:
            continue
        try:
            text = path.read_text(errors="ignore")
        except OSError:
            continue
        for name in pattern.findall(strip_hdl_comments(text)):
            declarations.setdefault(name, []).append(path)

    errors: list[str] = []
    for name, paths in sorted(declarations.items()):
        if len(paths) > 1:
            where = ", ".join(str(p.relative_to(ROOT)) for p in paths)
            errors.append(f"duplicate module/package declaration '{name}': {where}")
    return errors, len(declarations)


def check_readme_catalog() -> tuple[list[str], int]:
    readme = IP_ROOT / "README.md"
    if not readme.is_file():
        return ["ip/README.md: missing"], 0
    text = readme.read_text(errors="ignore")
    section = re.search(r"(?ms)^##\s+Cores\s*$(.*?)(?=^##\s+|\Z)", text)
    if section is None:
        return ["ip/README.md: missing '## Cores' catalog table"], 0

    entries: list[str] = []
    for line in section.group(1).splitlines():
        match = re.match(r"^\|\s*`([^`]+)`\s*\|", line)
        if match:
            entries.append(match.group(1).strip())

    errors: list[str] = []
    for name in entries:
        if not (IP_ROOT / name).is_dir():
            errors.append(f"ip/README.md: catalog entry '{name}' has no directory ip/{name}")
    return errors, len(entries)


def main() -> int:
    errors: list[str] = []

    components = sorted(IP_ROOT.glob("*/component.xml"))
    for component in components:
        errors.extend(check_component(component))

    packaging_tcls = sorted(
        p
        for p in IP_ROOT.glob("*/*.tcl")
        if "proc make_ip" in p.read_text(errors="ignore")
    )
    for tcl in packaging_tcls:
        errors.extend(check_packaging_tcl(tcl))

    duplicate_errors, declaration_count = check_duplicate_declarations()
    errors.extend(duplicate_errors)

    readme_errors, readme_entries = check_readme_catalog()
    errors.extend(readme_errors)

    core_dirs = sorted(p for p in IP_ROOT.iterdir() if p.is_dir())
    driver_count = 0
    for core_dir in core_dirs:
        driver_errors, count, _headers = check_c_driver(core_dir)
        errors.extend(driver_errors)
        driver_count += count

    summary = (
        f"{len(components)} component packages, {len(packaging_tcls)} packaging Tcl "
        f"scripts, {declaration_count} HDL declarations, {readme_entries} README "
        f"catalog entries, {len(core_dirs)} C driver directories ({driver_count} sources)"
    )
    if errors:
        for err in errors:
            print(f"ERROR: {err}", file=sys.stderr)
        print(f"FAIL: {len(errors)} error(s); checked {summary}")
        return 1

    print(f"OK: IP catalog valid ({summary})")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
