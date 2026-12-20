# Zion-FPGA-Reference-Design

## Project Summary

Zion-FPGA-Reference-Design holds the programmable-logic (PL) reference design for Zion on the AMD Kria K26 SOM, for both the KR260 and the KV260 carrier boards. It is a small, scripted Vivado design. The block design (`projects/zion/bd/zion_bd.tcl`) has a Zynq UltraScale+ PS configured from the Kria SOM board preset, a processor system reset, an AXI SmartConnect, an AXI GPIO (4 outputs, 4 inputs with interrupt), a two-flop synchronizer (`projects/zion/rtl/zion_gpio_sync.v`) on the asynchronous PMOD inputs, and an AXI interrupt controller whose output goes to the PS on `pl_ps_irq0[0]`. The APU GIC and the RPU GIC both receive that interrupt, so either Linux or the R5 firmware can own the peripherals. Shared pin constraints live in `projects/zion/constraints/pmod_common.xdc`; the per-board files hold only board-specific content. `scripts/create_project.tcl` creates one project per board and `scripts/build.tcl` runs synthesis, implementation and bitstream generation, then exports a fixed XSA that includes the bitstream. The AXI address map, register offsets and interrupt numbers that Zion-HAL, Zion-RPU and the device tree need are in [docs/address-map.md](docs/address-map.md). Nothing here has been run in Vivado yet: the Tcl has only had a static check (`make lint`), and the KR260 pin assignments still need checking against AMD's carrier documentation. CI cannot build this repository because Vivado is not installed there, so `make build` only prints a message and `make lint` is the only target CI can meaningfully run. Bitstreams are built by hand and attached to tagged releases. Open review findings are tracked in [issues.md](issues.md).


## RTL language

The IP catalog RTL is SystemVerilog. All former VHDL sources were ported one-to-one to creative `.sv` file names under `sv_forge/` directories, with Soccentric / Sandesh Ghimire copyright headers; module/entity names remain stable. See [docs/systemverilog-port.md](docs/systemverilog-port.md).

## Repository layout

- `ip/` — standalone, reusable IP catalog. Each core keeps its own sources and
  metadata; nothing here belongs to a project. See `ip/README.md`.
- `projects/` — one directory per Vivado project. The Kria K26 design lives in
  `projects/zion/`; the migrated hdl reference designs live under
  `projects/<board>/<variant>/`. Each project has an `ip.list` naming the catalog
  IP it uses (empty if it only uses AMD catalog IP).
- `scripts/` — project creation, build, simulation and lint helpers shared by
  the repository. `scripts/create_hdl_project.tcl` runs one migrated hdl project.
- `docs/` — address maps and integration notes.

Only the IP listed in a project's `ip.list` is added to that project; the full
`ip/` catalog is never added wholesale.

## Feature Status

|   # | Name / Description                                                                                          | Implemented?                                                              | Test Coverage?                               | Manual Test                                             |
| --: | ----------------------------------------------------------------------------------------------------------- | ------------------------------------------------------------------------- | -------------------------------------------- | ------------------------------------------------------- |
|   1 | Block design script: PS (Kria SOM preset), proc reset, SmartConnect, AXI GPIO, AXI INTC, input synchronizer | Written, not yet built in Vivado                                          | `make lint` (Tcl completeness)               | [ ] Run `make project` in Vivado 2025.2                 |
|   2 | Interrupt routing: GPIO -> AXI INTC -> `pl_ps_irq0[0]` (SPI 89 / GIC ID 121)                                | Written, not yet built                                                    | None                                         | [ ] Check the IRQ on the APU (Linux) and on the RPU     |
|   3 | Project creation for KR260 / KV260 with a carrier-aware SOM board part and carrier connections              | Written, not yet run                                                      | `make lint`                                  | [ ] `make project BOARD=kr260` and `BOARD=kv260`        |
|   4 | Vivado version gate (exactly 2025.2) in the Makefile and the Tcl helper                                     | Written                                                                   | Makefile path exercised with a stub `vivado` | [ ] Confirm the check passes under 2025.2               |
|   5 | Build: synth -> impl -> `.bit` + `.bit.bin` + `.xsa` in `build/<board>/`, failing on a bad run              | Written, not yet run                                                      | None                                         | [ ] `make bitstream` produces all three files per board |
|   6 | Shared PMOD constraints (`pmod_common.xdc`)                                                                 | Written; KV260 pin set verified against AMD's KV260/Kria-PYNQ constraints | None                                         | [ ] Confirm physical header pin order on hardware       |
|   7 | KR260 pin constraints (PMOD1)                                                                               | Written, pins are a guess (TBD)                                           | None                                         | [ ] Check against the AMD KR260 XDC / schematic         |
|   8 | Address map, register offsets and IRQ documentation for HAL / device tree                                   | Written                                                                   | None                                         | [ ] Compare with the SDT / `lopper` output from the XSA |
|   9 | Asynchronous-input synchronizer on `gpio_in`                                                                | Written, not yet built                                                    | None                                         | [ ] Confirm the interrupt latency/behaviour on hardware |
|  10 | Tagged releases with `.bit` + `.bit.bin` + `.xsa` per board                                                 | Not done yet                                                              | None                                         | [ ] First release                                       |
|  11 | meta-zion recipe that fetches release outputs                                                               | Not done yet                                                              | None                                         | [ ] Recipe added in meta-zion                           |
|  12 | Zion-HAL "ZION" AXI register block (`platform_zynq.h` contract)                                             | Not done yet                                                              | None                                         | [ ] Future custom IP                                    |
|  13 | Self-checking testbench for the input synchronizer (`make sim`)                                             | Written, not yet run (no simulator in CI)                                 | `projects/zion/tb/zion_gpio_sync_tb.v`                     | [ ] `make sim` passes under 2025.2                      |

## Boards

| Board                       | SOM | Part                  | Pins used                  | Constraints             |
| --------------------------- | --- | --------------------- | -------------------------- | ----------------------- |
| KR260 Robotics Starter Kit  | K26 | `xck26-sfvc784-2LV-c` | PMOD1, 8 pins (TBD: check) | `projects/zion/constraints/kr260.xdc` |
| KV260 Vision AI Starter Kit | K26 | `xck26-sfvc784-2LV-c` | PMOD J2, 8 pins            | `projects/zion/constraints/kv260.xdc` |

The block design and address map are the same on both boards. Only the constraints and the SOM/carrier board parts in `create_project.tcl` differ. The project picks the newest installed carrier-aware SOM board part (`kv260_som` or `kr260_som`) and falls back, with a warning, to the generic production `k26c` SOM part, which carries the SOM preset but no carrier PS presets. Vivado's board store must have the corresponding files installed.

## Tool version

Vivado **2025.2**, and only that version. It matches the AMD `rel-v2025.2` layers that meta-zion uses (scarthgap), so the XSA matches the Yocto BSP and device-tree flow. `make project`/`make bitstream` check `vivado -version`. `scripts/vivado_common.tcl` checks `version -short` for both entry scripts and stops on any other version.

## Commands

```sh
make help                      # list targets
make build                     # CI entry point: prints a message, builds nothing
make sim                       # run tb/zion_gpio_sync_tb.v in XSim (needs Vivado)
make lint                      # static checks on all boards, Tcl/XDC and herdr.sh (no Vivado needed)
make boards                    # list every buildable board/project (2 Zion carriers + 25 HDL projects)
make check-boards              # validate every board/project definition (no Vivado needed)
make project   BOARD=kr260     # create build/kr260/project/zion_kr260.xpr
make bitstream BOARD=kv260     # project + build -> build/kv260/zion_kv260.{bit,bit.bin,xsa}
make bitstream                 # both boards (BOARD defaults to "kr260 kv260")
make hdl-project HDL_BOARD=u96v2_sbc HDL_PROJECT=base  # build one migrated HDL project
make hdl-all                   # build every migrated HDL board/variant
make all-boards                # build both Zion carriers and every migrated HDL project
make clean                     # remove build/ and Vivado scratch files
```

`project` reuses an existing project instead of re-creating it; pass `FORCE=1` to recreate. `project` and `bitstream` need Vivado 2025.2 on `PATH`. Optional variables: `JOBS=<n>` (default 4), `VIVADO=<path to vivado>`, `FORCE=1`. Nothing uses sudo.

Without make:

```sh
vivado -mode batch -source scripts/create_project.tcl -tclargs kr260
vivado -mode batch -source scripts/build.tcl -tclargs kr260 8
```

## Releases

Each tagged release carries one `.bit`, one `.bit.bin` and one `.xsa` per board (`zion_kr260.bit`, `zion_kr260.bit.bin`, `zion_kr260.xsa`, and the same three for `zion_kv260`). `make bitstream` enables `BIN_FILE` on `write_bitstream`, so the `.bit.bin` that `fpga_manager`/`fpgautil` loads comes out of the same run rather than a separate conversion. Someone builds the three files by hand with Vivado 2025.2 from the tagged commit, then attaches them to the release. CI does not produce them. No release exists yet.

## Yocto integration

meta-zion already has `zion-fpga-loader`. At boot it loads `/lib/firmware/zion.bit.bin`, and `/lib/firmware/zion.dtbo` if present, using `fpgautil`. If the files are missing it does nothing. A recipe in meta-zion will later fetch this repository's release outputs and install them there (the `.bit.bin` is already a release artifact, so the recipe only has to copy files and build the overlay from the XSA). **That recipe has not been written yet.** All Yocto code stays in meta-zion; this repository contains no layers or recipes.

## Limitations

- Not yet built in Vivado. The Tcl has only had a static check (`make lint`). PS `CONFIG.*` property names and IP parameter names may need small fixes on the first real run.
- KR260 pins are an unconfirmed assumption (same SOM240_1 signals as the KV260 PMOD). The KV260 pin set is verified against AMD's published KV260 constraints, but the mapping from GPIO bit to physical header pin has not been checked on either board. See the notes in `projects/zion/constraints/`.
- The board-part revision is not pinned. The newest installed SOM / carrier part is used, and the carrier connection string is built from the carrier part's revision.
- The design relies on a carrier-aware Kria SOM board part for carrier PS presets; with the `k26c` fallback the exported XSA describes fewer PS peripherals than the BSP device tree enables (the build warns about it).
- The interrupt reaches both the APU and RPU GICs. The software side must make sure only one of them enables it (see [docs/address-map.md](docs/address-map.md)).
- Only `M_AXI_HPM0_FPD` is used. There is no HPM0_LPD path for low-latency RPU access, no DMA, and no PL-to-PS data path.
- The design does not yet provide the "ZION" AXI register block that Zion-HAL's PS-PL backend expects, so `0xA000_0000`/`0xA001_0000` are reserved and unused.
- The synchronizer testbench (`make sim`) has not been run yet; nothing else in the design has a testbench, because a PS + soft-IP block design has nothing to simulate without the PS models.

use this docker image to build and test gusanagy/xilinx-vivado:2024.1-x11
