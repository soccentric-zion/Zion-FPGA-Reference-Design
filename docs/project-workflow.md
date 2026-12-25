# Project workflow — any board, any IP, template by default

This repository builds two kinds of Vivado projects:

- the Zion reference design for the Kria K26 carriers (`kr260`, `kv260`), and
- template projects for **any registered board** (`16` boards: the two Kria
  carriers plus all Avnet/Tria board families vendored under `bdf/`).

Every project starts from the same template (`templates/project/`) and selects
reusable catalog IP from `ip/` through its `ip.list`. The board metadata,
project template and IP catalog are shared by the Makefile, the generic Vivado
scripts and the release packager.

## 1. Discover boards and IP

```sh
make boards     # all boards + existing reference projects + IP count
make ip-list    # every core in ip/ (101 cores, each with a C firmware driver)
```

`scripts/board_registry.py` is the single source of truth for board metadata
(part, board part, PS family, default project). It derives the Avnet/Tria
entries from the existing migrated projects and `bdf/`, and carries the Kria
K26 SOM/carrier patterns for `kr260`/`kv260`.

## 2. Create a template project

No Vivado is needed to scaffold the project files:

```sh
make new-project BOARD=u96v2_sbc PROJECT=demo IPS="debounce led_mgr"
# or, using the default project name "template":
make new-project BOARD=kr260
```

This creates `projects/<board>/<project>/` with:

- `project.meta` — board/part/board_part/family metadata
- `bd.tcl` — baseline block design (`create_project_bd`: board PS preset +
  `proc_sys_reset` + one instance of every IP in `ip.list`; AXI4-Lite slaves are
  auto-connected through a SmartConnect with automatic address assignment,
  clock/reset pins are connected to the PS domain, scalar inputs are tied off
  and non-AXI bus interfaces are exposed as BD ports), customizable per project
- `constraints.xdc` — project-local constraints
- `ip.list` — selected catalog IP (managed by `make add-ip`/`remove-ip`)
- `create_project.tcl` — entry note pointing at the Make targets
- `README.md` — per-project usage summary

Then create the Vivado project for any board:

```sh
make project BOARD=u96v2_sbc PROJECT=demo
```

- `make project BOARD=kr260` / `BOARD=kv260` with no `PROJECT` keeps the
  existing Zion reference-design flow.
- `make project BOARD=<board>` with no `PROJECT` creates/uses the default
  `template` project for that board.
- An existing migrated reference project such as
  `make project BOARD=u96v2_sbc PROJECT=base` is delegated to the migrated HDL
  flow (`scripts/create_hdl_project.tcl`) so it can also be built/shipped the
  same way.

## 3. Add or remove IP at any time

```sh
make add-ip    BOARD=u96v2_sbc PROJECT=demo IPS="PWM_w_Int adc_dac_spi_bridge"
make remove-ip BOARD=u96v2_sbc PROJECT=demo IPS="led_mgr"
# for the shared Zion project:
make add-ip PROJECT_DIR=projects/zion IPS="debounce"
```

`add-ip` validates every name against `ip/<name>/src/reg_map.h`, is idempotent,
and automatically adds `interfaces` when a selected core references
`custom.com:interface:*`. The next `make project` applies `ip.list` through
`scripts/ip_common.tcl`:

- packaged IP (`component.xml`) → IP repository path (`ip_repo_paths`)
- plain RTL → source files added to `sources_1`
- `ip/interfaces` → XML interface repository path

Every package declares Zynq UltraScale+ (`ZYNQUPLUS`) support in addition to
the 7-series families, so the same catalog IP can be used on every registered
board.

## 4. Build and ship

```sh
make bitstream BOARD=u96v2_sbc PROJECT=demo      # -> build/u96v2_sbc/demo/*.{bit,bit.bin,xsa}
make ship      BOARD=u96v2_sbc PROJECT=demo      # -> build/release/u96v2_sbc/demo/
make ship      BOARD=kr260                       # Zion contract release (build/release/kr260/)
```

`make ship` stages the built `.bit`/`.bit.bin`/`.xsa` when present, project
overlays (compiled with `dtc` when available), and the C firmware drivers for
every IP in `ip.list` under `firmware/ip/<ip>/`, plus `manifest.txt` and
`SHA256SUMS`. Set `REQUIRE_ARTIFACTS=1` to make a missing bitstream/XSA a hard
error instead of a firmware-only staging warning. For the Zion project the
release keeps the firmware contract names (`zion.bit.bin`, `zion.xsa`,
`zion-overlay.dts`/`zion.dtbo`).

## 5. Firmware driver contract

Every `ip/<core>/src/` directory is self-contained and portable C99:

- `reg_map.h` — register offsets, bit-field macros and packed register struct
  (or an explicit `HAS_MMIO 0u` declaration for non-MMIO/scaffold cores)
- `<core>.h` / `<core>.c` — `zion_<core>_init()` plus checked register helpers
  and core-specific accessors. Filenames are the lower-case, underscore-sanitised
  core name (e.g. `pwm_w_int.h`, `xilinx_com_user_alpha_control_1_0.h`); the
  register-map header is always literally `reg_map.h`.

Use the same source on RPU bare-metal (pass the PL physical base address) and
on the APU/Linux side (pass the `mmap()`/UIO virtual address). `make lint` /
`make ip-check` verifies the files exist and compiles every driver with
`-std=c99 -Wall -Wextra -Werror` when a host compiler is present.
