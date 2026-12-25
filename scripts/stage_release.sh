#!/usr/bin/env bash
# stage_release.sh — stage one board's artifacts under the firmware contract.
#
# Usage: scripts/stage_release.sh <kr260|kv260>
#
# Inputs:  build/<board>/zion_<board>.{bit,bit.bin,xsa}
# Outputs: build/release/<board>/
#            zion.bit.bin     (fpga_manager / fpgautil payload)
#            zion.bit         (Vivado bitstream container)
#            zion.xsa         (hardware handoff)
#            zion-overlay.dts (reference overlay; docs/address-map.md)
#            zion.dtbo        (compiled overlay, when dtc is available)
#            SHA256SUMS       (checksums of all staged files except itself)
#            manifest.txt     (board, git revision, artifact list)

set -Eeuo pipefail

if [[ $# -ne 1 ]]; then
    echo "usage: $0 <kr260|kv260>" >&2
    exit 2
fi

board="$1"
case "$board" in
    kr260|kv260) ;;
    *) echo "ERROR: unknown board '$board' (expected kr260 or kv260)" >&2; exit 1 ;;
esac

repo_root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd -P)"
src_dir="$repo_root/build/$board"
out_dir="$repo_root/build/release/$board"

bit="$src_dir/zion_${board}.bit"
bin="$src_dir/zion_${board}.bit.bin"
xsa="$src_dir/zion_${board}.xsa"
overlay="$repo_root/projects/zion/overlay/zion-overlay.dts"

for f in "$bit" "$bin" "$xsa"; do
    if [[ ! -f "$f" ]]; then
        echo "ERROR: missing $f; run 'make bitstream BOARD=$board' first" >&2
        exit 1
    fi
done
if [[ ! -f "$overlay" ]]; then
    echo "ERROR: missing overlay source $overlay" >&2
    exit 1
fi

rm -rf "$out_dir"
mkdir -p "$out_dir"

cp -f "$bit" "$out_dir/zion.bit"
cp -f "$bin" "$out_dir/zion.bit.bin"
cp -f "$xsa" "$out_dir/zion.xsa"
cp -f "$overlay" "$out_dir/zion-overlay.dts"

if command -v dtc >/dev/null 2>&1; then
    if dtc -@ -I dts -O dtb -o "$out_dir/zion.dtbo" "$out_dir/zion-overlay.dts" >/dev/null 2>&1; then
        echo "INFO: compiled $out_dir/zion.dtbo"
    else
        echo "WARNING: dtc could not compile the reference overlay; keeping zion-overlay.dts only" >&2
        rm -f "$out_dir/zion.dtbo"
    fi
else
    echo "WARNING: dtc not installed; keeping the reference overlay as zion-overlay.dts" >&2
fi

revision="unknown"
if command -v git >/dev/null 2>&1 && git -C "$repo_root" rev-parse --short HEAD >/dev/null 2>&1; then
    revision="$(git -C "$repo_root" rev-parse HEAD)"
fi

{
    echo "board=$board"
    echo "revision=$revision"
    echo "firmware=zion.bit.bin"
    echo "overlay=zion.dtbo"
    echo "xsa=zion.xsa"
} > "$out_dir/manifest.txt"

(
    cd "$out_dir"
    files=()
    while IFS= read -r -d '' f; do
        files+=("${f#./}")
    done < <(find . -maxdepth 1 -type f ! -name SHA256SUMS -print0 | sort -z)
    sha256sum "${files[@]}" > SHA256SUMS
)

echo "INFO: staged $board release in $out_dir"
ls -1 "$out_dir"
