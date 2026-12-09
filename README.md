# Zion-FPGA-Reference-Design

## Project Summary

Zion-FPGA-Reference-Design holds the programmable-logic (PL) reference design for Zion on the AMD Kria K26 SOM, for both the KR260 and the KV260 carrier boards. It is a small, scripted Vivado design. The block design (`bd/zion_bd.tcl`) has a Zynq UltraScale+ PS configured from the K26 board preset, a processor system reset, an AXI SmartConnect, an AXI GPIO (4 outputs, 4 inputs with interrupt) and an AXI interrupt controller whose output goes to the PS on `pl_ps_irq0[0]`. The APU GIC and the RPU GIC both receive that interrupt, so either Linux or the R5 firmware can own the peripherals. Board-specific pins live in `constraints/<board>.xdc`. `scripts/create_project.tcl` creates one project per board and `scripts/build.tcl` runs synthesis, implementation and bitstream generation, then exports a fixed XSA that includes the bitstream. The AXI address map and interrupt numbers that Zion-HAL, Zion-RPU and the device tree need are in [docs/address-map.md](docs/address-map.md). Nothing here has been run in Vivado yet: the Tcl has only had a syntax check with `tclsh`, and the pin assignments need checking against AMD's carrier documentation. CI cannot build this repository because Vivado is not installed there, so `make build` only prints a message. Bitstreams are built by hand and attached to tagged releases.

## Feature Status

| # | Name / Description | Implemented? | Test Coverage? | Manual Test |
|---:|---|---|---|---|
| 1 | Block design script: PS (K26 preset), proc reset, SmartConnect, AXI GPIO, AXI INTC | Written, not yet built in Vivado | Tcl syntax check only (`tclsh`) | [ ] Run `make project` in Vivado 2025.2 |
| 2 | Interrupt routing: GPIO -> AXI INTC -> `pl_ps_irq0[0]` (SPI 89 / GIC ID 121) | Written, not yet built | None | [ ] Check the IRQ on the APU (Linux) and on the RPU |
| 3 | Project creation for KR260 / KV260 with K26 board part and carrier connections | Written, not yet run | Tcl syntax check only | [ ] `make project BOARD=kr260` and `BOARD=kv260` |
| 4 | Vivado version gate (exactly 2025.2) in the Makefile and both Tcl scripts | Written | Makefile path checked without Vivado | [ ] Confirm the check passes under 2025.2 |
| 5 | Build: synth -> impl -> `.bit` + `.xsa` (with bitstream) in `build/<board>/` | Written, not yet run | None | [ ] `make bitstream` produces both files per board |
| 6 | KV260 pin constraints (PMOD J2) | Written; pin set verified against AMD's KV260/Kria-PYNQ constraints | None | [ ] Confirm physical header pin order on hardware |
| 7 | KR260 pin constraints (PMOD1) | Written, pins are a guess (TBD) | None | [ ] Check against the AMD KR260 XDC / schematic |
| 8 | Address map and IRQ documentation for HAL / device tree | Written | None | [ ] Compare with the SDT / `lopper` output from the XSA |
| 9 | Tagged releases with `.bit` + `.xsa` per board | Not done yet | None | [ ] First release |
| 10 | meta-zion recipe that fetches release outputs | Not done yet | None | [ ] Recipe added in meta-zion |
| 11 | Zion-HAL "ZION" AXI register block (`platform_zynq.h` contract) | Not done yet | None | [ ] Future custom IP |

## Boards

| Board | SOM | Part | Pins used | Constraints |
|---|---|---|---|---|
| KR260 Robotics Starter Kit | K26 | `xck26-sfvc784-2LV-c` | PMOD1, 8 pins (TBD: check) | `constraints/kr260.xdc` |
| KV260 Vision AI Starter Kit | K26 | `xck26-sfvc784-2LV-c` | PMOD J2, 8 pins | `constraints/kv260.xdc` |

The block design and address map are the same on both boards. Only the XDC and the carrier board connection set in `create_project.tcl` differ. The project uses the latest installed `k26c` SOM board part and the matching carrier part (`kr260_carrier` or `kv260_carrier`). Vivado's board store must have them installed.

## Tool version

Vivado **2025.2**, and only that version. It matches the AMD `rel-v2025.2` layers that meta-zion uses (scarthgap), so the XSA matches the Yocto BSP and device-tree flow. `make project`/`make bitstream` check `vivado -version`. `create_project.tcl` and `build.tcl` check `version -short` and stop on any other version.

## Commands

```sh
make help                      # list targets
make build                     # CI entry point: prints a message, builds nothing
make project   BOARD=kr260     # create build/kr260/project/zion_kr260.xpr
make bitstream BOARD=kv260     # project + build -> build/kv260/zion_kv260.{bit,bit.bin,xsa}
make bitstream                 # both boards (BOARD defaults to "kr260 kv260")
make clean                     # remove build/ and Vivado scratch files
```

`project` and `bitstream` need Vivado 2025.2 on `PATH`. Optional variables: `JOBS=<n>` (default 4) and `VIVADO=<path to vivado>`. Nothing uses sudo.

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

- Not yet built in Vivado. The Tcl has only had a syntax check (`tclsh`). PS `CONFIG.*` property names and IP parameter names may need small fixes on the first real run.
- KR260 pins are an unconfirmed assumption (same SOM240_1 signals as the KV260 PMOD). KV260 pins come from public references. The mapping from GPIO bit to physical header pin has not been checked on either board. See the TBD notes in each XDC.
- The board-part revision is not pinned. The newest installed `k26c` / carrier part is used, and the carrier connection string is built from the carrier part's revision.
- The interrupt reaches both the APU and RPU GICs. The software side must make sure only one of them enables it (see [docs/address-map.md](docs/address-map.md)).
- Only `M_AXI_HPM0_FPD` is used. There is no HPM0_LPD path for low-latency RPU access, no DMA, and no PL-to-PS data path.
- The design does not yet provide the "ZION" AXI register block that Zion-HAL's PS-PL backend expects.
- No simulation or testbench.
