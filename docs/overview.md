# Zion-FPGA-Reference-Design

## Summary

Zion-FPGA-Reference-Design is the programmable-logic (PL) reference design for **Zion** on the AMD Kria K26 SOM, supporting the **KR260** and **KV260** carrier boards. It is a scripted Vivado 2025.2 design plus a reusable SystemVerilog IP catalog and 25 migrated HDL reference board/variant projects.

The Zion block design (`projects/zion/bd/zion_bd.tcl`) contains:

- Zynq UltraScale+ PS configured from the Kria K26 SOM preset
- Processor System Reset (`proc_sys_reset`)
- AXI SmartConnect (1 slave interface → 3 master interfaces)
- ZION v1.0 AXI4-Lite control/status block (`zion_ctrl`) at `0xA000_0000`
- AXI GPIO (4-bit output, 4-bit input with interrupt)
- AXI Interrupt Controller driving the PS on `pl_ps_irq0[0]` (SPI 89 / GIC ID 121)
- Two-flop synchronizer (`zion_gpio_sync`) on the asynchronous PMOD inputs

A shared AXI address map and interrupt ownership notes live in [docs/address-map.md](address-map.md). Review findings are tracked in [issues.md](../issues.md) and the current action list in [task.md](../task.md).

## Vivado Project Screenshot

![Vivado project block diagram for zion_bd](images/zion-vivado-project.png)

*Vivado block design view of the Zion project (`zion_bd`): PS → AXI SmartConnect → ZION control / AXI GPIO / AXI INTC, with the PMOD input synchronizer and interrupt path to `pl_ps_irq0[0]`.*

## IP Catalog

The reusable IP catalog lives under [`ip/`](../ip/README.md). Each core keeps its own SystemVerilog sources under `sv_forge/` with creative file names, stable module names, and SOCCENTRIC / Sandesh Ghimire copyright headers.

| IP Core | Type | Description |
|---|---|---|
| `cam_interface` | packaged custom IP | MT9M114 camera interface |
| `custom_hdmi_in` | packaged custom IP | custom HDMI input |
| `custom_hdmi_out` | packaged custom IP | custom HDMI output |
| `debounce` | packaging Tcl + RTL | input debounce |
| `hdmi_720p` | packaging Tcl + RTL | 720p HDMI |
| `interfaces` | IP-XACT metadata | shared interface definitions |
| `led_mgr` | packaging Tcl + RTL | LED manager |
| `microphone_mgr` | packaging Tcl + RTL | microphone manager |
| `onsemi_vita_cam` | packaged custom IP | ON Semiconductor VITA camera |
| `onsemi_vita_spi` | packaged custom IP | ON Semiconductor VITA SPI |
| `PWM_w_Int` | packaged custom IP | PWM with interrupt; used by `u96v2_sbc/base` |
| `signal_duplication_block` | plain SystemVerilog | signal duplicator |
| `spi_interface` | packaging Tcl + RTL | SPI interface |
| `SysGen_pdm_filt_v1_0` | packaged SysGen IP | PDM filter |
| `tcm_receiver` | packaged custom IP | TCM receiver |
| `v_osd_v6_0` | packaged/logicore IP | OSD; port-compatible SystemVerilog black-box shell (no logic/cmodel) |
| `vtiming_gen` | packaging Tcl + RTL | video timing generator |
| `xilinx.com_user_alpha_control_1.0` | packaged custom IP | alpha control |
| `xilinx.com_user_Subset_1.0` | packaged custom IP | subset block |
| `xilinx_pcie_2_1_ep_7x` | vendor IP sources | PCIe endpoint 7-series |
| `zed_ali3_controller` | packaging Tcl + RTL | Zed ALI3 controller |
| `zed_hdmi_out` | packaged custom IP | Zed HDMI output |

Only IP listed in a project's `ip.list` is added to that project; the full catalog is never added wholesale. The catalog also includes 79 reserved scaffold cores (metadata + placeholder RTL) documented in [ip/README.md](../ip/README.md); `microphone_PDM` was removed because its generated products were excluded from the import. See [docs/systemverilog-port.md](systemverilog-port.md) for the VHDL → SystemVerilog file map.

### Boards

| Board | SOM | Part | Zion pins | Constraints |
|---|---|---|---|---|
| KR260 Robotics Starter Kit | K26 | `xck26-sfvc784-2LV-c` | PMOD1, 8 pins | `projects/zion/constraints/kr260.xdc` |
| KV260 Vision AI Starter Kit | K26 | `xck26-sfvc784-2LV-c` | PMOD J2, 8 pins | `projects/zion/constraints/kv260.xdc` |

There are also **25 migrated HDL board/variant projects** under `projects/<board>/<variant>/`, discoverable with `make boards`. `make check-boards` validates all 2 Zion carriers + 25 HDL projects.

### Build

Builds run in **Docker** by default via the 2024.1 test container (test artifacts only). Pass `VIVADO=vivado` to use a native **Vivado 2025.2** install on `PATH` instead.

```sh
make boards                    # list every buildable board/project
make check-boards              # validate every board/project (no Vivado)
make ip-check                  # validate IP catalog metadata/packaging (no Vivado)
make lint                      # board + IP + Python + Tcl/XDC checks (no Vivado)
make project   BOARD=kr260     # create build/kr260/project/zion_kr260.xpr
make bitstream BOARD=kv260     # project + build -> build/kv260/zion_kv260.{bit,bit.bin,xsa}
make bitstream                 # both Zion boards
make release   BOARD=kr260     # bitstreams + stage zion.bit.bin/.xsa/overlay + SHA256SUMS
make overlay                   # compile projects/zion/overlay/zion-overlay.dts with dtc
make hdl-project HDL_BOARD=u96v2_sbc HDL_PROJECT=base
make hdl-all                   # build every migrated HDL board/variant
make all-boards                # both Zion carriers + every migrated HDL project
make all                       # same as all-boards: build every board/project
make sim                       # run projects/zion/tb/*_tb.v in XSim (sync + zion_ctrl)
make clean                     # remove build/ and Vivado scratch files
```

### Any board, any IP, template projects

Every registered board (the two Kria carriers plus all 14 Avnet/Tria board
families under `projects/`) can create a template project, add any catalog IP,
and ship the result:

```sh
make boards                                      # every board + project + IP count
make ip-list                                     # every core in ip/
make new-project BOARD=u96v2_sbc PROJECT=demo IPS="debounce led_mgr"
make add-ip      BOARD=u96v2_sbc PROJECT=demo IPS="PWM_w_Int"
make project     BOARD=u96v2_sbc PROJECT=demo    # Vivado project from the template
make bitstream   BOARD=u96v2_sbc PROJECT=demo    # build/... -> bit/bit.bin/xsa
make ship        BOARD=u96v2_sbc PROJECT=demo    # artifacts + firmware drivers + manifest
make ship        BOARD=kr260                     # Zion firmware-contract release
```

`make new-project` (no Vivado needed) creates `projects/<board>/<project>/`
from `templates/project/` with `project.meta`, `bd.tcl`, `constraints.xdc` and
`ip.list`. Every IP in `ip.list` is packaged (all implemented catalog cores have
`component.xml`) and instantiated in the block design by `bd.tcl`; AXI4-Lite
slaves are connected through a SmartConnect with automatic address assignment.
`make project BOARD=kr260|kv260` with no `PROJECT` still creates the original
Zion design; any other board without `PROJECT` defaults to the `template`
project. See [docs/project-workflow.md](project-workflow.md) for the
complete workflow and the firmware driver contract.

Every IP core under `ip/<core>/src/` carries a portable C99 firmware driver
(`reg_map.h`, `<core>.h`, `<core>.c`) usable from both RPU bare-metal and
APU/Linux applications; `make ship` packages the drivers for the project's
`ip.list` under `firmware/ip/`.

Optional variables: `JOBS=<n>` (default 4; also passed to migrated HDL builds),
`VIVADO=<path>`, `FORCE=1` (recreate an existing Zion project), `HDL_CLEAN=yes`
(reset an existing migrated HDL project instead of recreating it). The default
Docker build supports Docker or Podman (`VIVADO_CONTAINER_ENGINE=docker|podman`);
pass `VIVADO=vivado` for a native Vivado. See
[projects/README.md](../projects/README.md) for the migrated HDL project layout.

### Repository Layout

- `ip/` — reusable SystemVerilog IP catalog ([ip/README.md](../ip/README.md))
- `projects/` — Zion project plus migrated HDL board/variant projects
- `bdf/` — vendored `custom-tria` board definition files ([bdf/README.md](../bdf/README.md))
- `scripts/` — project creation, build, simulation, release staging, board/IP validation and lint helpers (`board_registry.py`, `project_tool.py`, `ship_project.py` for the generic template flow)
- `templates/` — default project template (`templates/project/`) copied by `make new-project`
- `docs/` — address map, SystemVerilog port map and diagrams
- `task.md` — review findings and their fix status

### Status & Notes

- The Zion design and scripts pass static checks (`make lint`: board checks, IP catalog checks, Python syntax and Tcl/XDC lint). The previous 2024.1 test-container record is retained in `issues.md`; the new `zion_ctrl` block and 2025.2 flow still need a real Vivado 2025.2 run. They have not yet been checked on hardware.
- KR260 pin assignments are an unconfirmed assumption; verify against AMD's carrier documentation before hardware use.
- Two migrated designs (`uz7ev_evcc/hdmi` and `uz7ev_evcc/hdmi_v`) instantiate the licensed HDMI RX/TX subsystems. `make hdl-all`/`make all` report them as `SKIP` when the installation only has a Design_Linking license; `make REQUIRE_LICENSES=1 all` makes that a hard failure.
- The KR260/KV260 builds require the Kria SOM/carrier board files in Vivado's board store; the migrated HDL designs use the vendored `custom-tria` board definitions under [`bdf/`](../bdf/README.md), which `scripts/create_hdl_project.tcl` adds to `board.repoPaths`.
- Bitstreams are built locally with Vivado 2025.2; `make release BOARD=<board>` stages `build/release/<board>/` with the firmware contract names `zion.bit.bin`, `zion.xsa`, `zion-overlay.dts`/`zion.dtbo`, `manifest.txt` and `SHA256SUMS`. CI only runs `make build` (no-op) and static lint checks.
- Yocto integration (`zion-fpga-loader`, `/lib/firmware/zion.bit.bin` plus `zion.dtbo`) lives in meta-zion; the recipe that fetches release artifacts is still a meta-zion follow-up. The reference overlay source is `projects/zion/overlay/zion-overlay.dts`; the authoritative overlay should come from the XSA via the SDT/lopper flow.

### Documentation

- [Address map and interrupts](address-map.md)
- [SystemVerilog port](systemverilog-port.md)
- [IP catalog](../ip/README.md)
- [Projects](../projects/README.md)
- [Project workflow — any board, any IP](project-workflow.md)
- [Verification checklist](verification-checklist.md)
- [Known issues](../issues.md)
