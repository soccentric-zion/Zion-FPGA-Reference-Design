#!/usr/bin/env bash
# vivado-docker.sh — run Vivado in a container when no native Vivado is installed.
#
# The Makefile uses this automatically when `vivado` is not on PATH, so
# `make project`, `make bitstream`, `make sim` and `make ip-package` work in
# environments (like this repo's CI/dev boxes) that provide the fleet test image
# instead of a local Vivado install. Native Vivado on PATH always takes
# precedence.
#
# Environment:
#   VIVADO_IMAGE      container image to use (default: zion-vivado:2024.1)
#   VIVADO_BASE_IMAGE base for the automatic build (default: gusanagy/xilinx-vivado:2024.1-x11)
#   VIVADO_SETTINGS   settings64.sh inside the image
#   VIVADO_LD_PRELOAD override for the libudev workaround (default: container libudev)
#   VIVADO_CONTAINER_ENGINE  force docker or podman (default: auto-detect)
#
# All arguments are passed straight to vivado. The repository root is mounted
# at the same absolute path inside the container, so paths recorded in .xpr,
# DCP and simulation logs stay valid on the host. Existing license-file paths
# from XILINXD_LICENSE_FILE / LM_LICENSE_FILE are mounted read-only too; license
# server strings (port@host) are passed through as environment variables only.

set -Eeuo pipefail

repo_root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd -P)"
workdir="$(pwd -P)"
image="${VIVADO_IMAGE:-zion-vivado:2024.1}"
base_image="${VIVADO_BASE_IMAGE:-gusanagy/xilinx-vivado:2024.1-x11}"
settings="${VIVADO_SETTINGS:-/home/vivadouser/Vivado/2024.1/settings64.sh}"

engine="${VIVADO_CONTAINER_ENGINE:-}"
if [[ -z "$engine" ]]; then
    if command -v docker >/dev/null 2>&1; then
        engine=docker
    elif command -v podman >/dev/null 2>&1; then
        engine=podman
    else
        echo "vivado-docker.sh: neither docker nor podman found (install Vivado 2025.2 or a container engine)" >&2
        exit 127
    fi
fi
if ! command -v "$engine" >/dev/null 2>&1; then
    echo "vivado-docker.sh: container engine '$engine' not found" >&2
    exit 127
fi

if ! "$engine" image inspect "$image" >/dev/null 2>&1; then
    echo "vivado-docker.sh: building $image from $base_image with $engine ..." >&2
    "$engine" build --build-arg "BASE_IMAGE=$base_image" -t "$image" \
        -f "$repo_root/docker/Dockerfile" "$repo_root/docker" >&2
fi

# Vivado's license manager dlopen()s libudev after substituting tcmalloc,
# which crashes containers with "realloc(): invalid pointer" during
# launch_runs. Preloading the same libudev forces it to bind to the process
# allocator (AMD article 000034450).
preload="${VIVADO_LD_PRELOAD:-/lib/x86_64-linux-gnu/libudev.so.1}"

# Pass through the license/override variables if the caller set them.
env_args=()
for var in VIVADO_VERSION_OVERRIDE XILINXD_LICENSE_FILE LM_LICENSE_FILE XILINX_LOCAL_USER_DATA; do
    if [ -n "${!var+x}" ]; then
        env_args+=(-e "$var")
    fi
done

# Mount existing host license files/directories read-only unless they already
# live under the repository mount. Deduplicate across both env variables.
declare -A seen_mounts=()
mount_args=()
add_license_mounts() {
    local var="$1"
    local value="${!var:-}"
    [[ -n "$value" ]] || return 0
    local item real
    local IFS=':'
    for item in $value; do
        [[ -n "$item" && "$item" == /* ]] || continue
        if [[ -f "$item" || -d "$item" ]]; then
            real="$(readlink -f "$item" 2>/dev/null || printf '%s' "$item")"
            [[ "$real" == "$repo_root"/* ]] && continue
            if [[ -z "${seen_mounts[$real]:-}" ]]; then
                seen_mounts[$real]=1
                mount_args+=(-v "$real:$real:ro")
            fi
        fi
    done
}
add_license_mounts XILINXD_LICENSE_FILE
add_license_mounts LM_LICENSE_FILE

"$engine" run --rm \
    --user "$(id -u):$(id -g)" \
    --volume "$repo_root:$repo_root" \
    "${mount_args[@]}" \
    --workdir "$workdir" \
    -e HOME=/tmp/vivado-home \
    -e "VIVADO_SETTINGS=$settings" \
    -e "VIVADO_LD_PRELOAD=$preload" \
    "${env_args[@]}" \
    --entrypoint bash \
    "$image" -c '
        mkdir -p "$HOME"
        # shellcheck disable=SC1090
        source "$VIVADO_SETTINGS"
        export LD_PRELOAD="$VIVADO_LD_PRELOAD"
        exec vivado "$@"
    ' -- "$@"
