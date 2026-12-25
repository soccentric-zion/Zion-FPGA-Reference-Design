# Projects

Every Vivado project lives in its own directory here, separate from the reusable
IP catalog in `../ip/`.

## Zion project

`zion/` holds the Kria K26 reference design used by `make project BOARD=kr260|kv260`:

- `bd/zion_bd.tcl` (PS, ZION control block, AXI GPIO/INTC, synchronizer)
- `constraints/` (shared PMOD + per-board overrides)
- `rtl/` (`zion_gpio_sync.v`, `zion_ctrl.v`)
- `tb/` (`zion_gpio_sync_tb.v`, `zion_ctrl_tb.v`)
- `overlay/` (`zion-overlay.dts`, reference device-tree overlay)
- `ip.list` (currently empty; only AMD catalog IP is used)

## Template projects (any board, any IP)

`make new-project BOARD=<board> PROJECT=<name> [IPS="..."]` creates
`projects/<board>/<project>/` from `templates/project/` for any of the 16
registered boards (Kria `kr260`/`kv260` plus all vendored Avnet/Tria board
families). A template project contains `project.meta`, `bd.tcl`,
`constraints.xdc`, `ip.list` and `create_project.tcl`; `make add-ip` / `make
remove-ip` manage its IP selection and `make project` / `make bitstream` /
`make ship` create, build and package it. A board with no `PROJECT` uses the
default `template` project; `kr260`/`kv260` with no `PROJECT` still use the
`zion` reference design. See [`docs/project-workflow.md`](../docs/project-workflow.md).

## Migrated hdl projects

`<board>/<variant>/` matches the hdl `boards/<board>/<variant>/` layout. Each
directory contains:

- `<board>_<variant>.tcl` — block design / project helper procedures
- `<board>_<variant>.xdc` and any additional board XDC files
- `create_project.tcl` — project creation/build script adapted from the hdl
  `project_scripts` flow
- `ip.list` — catalog IP this project uses (one name per line; comments start
  with `#`)

Build one with:

```sh
make hdl-project HDL_BOARD=u96v2_sbc HDL_PROJECT=base
```

or directly:

```sh
vivado -mode batch -source scripts/create_hdl_project.tcl -tclargs u96v2_sbc base [jobs]
```

Use `HDL_CLEAN=yes` to open and reset an existing migrated project instead of
recreating it; `JOBS=<n>` controls parallel jobs for `hdl-project`/`hdl-all`.

The migrated hdl designs rely on the `custom-tria` board definition files. Those
are vendored under [`../bdf/`](../bdf/README.md) and registered automatically in
`board.repoPaths` by `scripts/create_hdl_project.tcl`, so no manual Vivado install
step is needed.

## Build all boards

List every migrated board/variant and validate its project files without Vivado:

```sh
make boards
make check-boards
make ip-check
make lint
```

Build one, all migrated HDL projects, or everything (Zion KR260/KV260 bitstreams
plus all 25 migrated HDL board/variant projects):

```sh
make hdl-project HDL_BOARD=u96v2_sbc HDL_PROJECT=base
make hdl-all
make all-boards     # every board/project
make all            # alias for all-boards
make sim            # Zion RTL testbenches in XSim (sync + zion_ctrl)
make ship           # stage artifacts + firmware drivers + manifest/checksums
make release BOARD=kr260  # stage zion.bit.bin/.xsa/overlay + SHA256SUMS
```

`HDL_PROJECTS` is discovered from `projects/*/*/create_project.tcl`, so every
board/variant directory with a `create_project.tcl` is included in `make
hdl-all`, `make all-boards` and `make check-boards`. `make lint` also runs
`scripts/check_boards.py`.

Each `hdl-all` run is logged to `build/hdl/<board>_<variant>.log`. Projects that
stop on a missing AMD IP license (the HDMI RX/TX subsystem in
`uz7ev_evcc/hdmi` and `uz7ev_evcc/hdmi_v`) are reported as `SKIP` so a fleet
build on a Design_Linking-only install still succeeds; use
`make REQUIRE_LICENSES=1 all` to turn that into an error.
