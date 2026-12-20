#!/usr/bin/env bash
# vivado-docker.sh — run Vivado in Docker when no native Vivado is installed.
#
# The Makefile uses this automatically when `vivado` is not on PATH, so
# `make project`, `make bitstream` and `make sim` work in environments (like
# this repo's CI/dev boxes) that provide the fleet test image instead of a
# local Vivado install. Native Vivado on PATH always takes precedence.
#
# Environment:
#   VIVADO_IMAGE      container image to use (default: zion-vivado:2024.1)
#   VIVADO_BASE_IMAGE base for the automatic build (default: gusanagy/xilinx-vivado:2024.1-x11)
#   VIVADO_SETTINGS   settings64.sh inside the image
#   VIVADO_LD_PRELOAD override for the libudev workaround (default: container libudev)
#
# All arguments are passed straight to vivado. The repository root is mounted
# at the same absolute path inside the container, so paths recorded in .xpr,
# DCP and simulation logs stay valid on the host.

set -Eeuo pipefail

repo_root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd -P)"
workdir="$(pwd -P)"
image="${VIVADO_IMAGE:-zion-vivado:2024.1}"
base_image="${VIVADO_BASE_IMAGE:-gusanagy/xilinx-vivado:2024.1-x11}"
settings="${VIVADO_SETTINGS:-/home/vivadouser/Vivado/2024.1/settings64.sh}"

if ! command -v docker >/dev/null 2>&1; then
    echo "vivado-docker.sh: docker not found (install Vivado 2025.2 or Docker)" >&2
    exit 127
fi

if ! docker image inspect "$image" >/dev/null 2>&1; then
    echo "vivado-docker.sh: building $image from $base_image ..." >&2
    docker build --build-arg "BASE_IMAGE=$base_image" -t "$image" \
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

# Current user needs a writable HOME; the image's vivadouser home is only
# usable when the host uid happens to match 1000.
docker run --rm \
    --user "$(id -u):$(id -g)" \
    --volume "$repo_root:$repo_root" \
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
