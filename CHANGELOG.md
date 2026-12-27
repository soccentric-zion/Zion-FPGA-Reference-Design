# Changelog

Notable changes to this repository, newest first.

## Unreleased

- Add the proprietary license notice, contributing guide, security policy and this changelog. License the repository under AGPL-3.0-only.

## 2026-12-27

- Standardise README and add getting started guide and system diagram

## 2026-12-25

- fix(boards): instantiate selected IP in zub1cg_sbc template project
- fix(boards): instantiate selected IP in uz7ev_evcc template project
- fix(boards): instantiate selected IP in uz3eg_pciec template project
- fix(boards): instantiate selected IP in uz3eg_iocc template project
- fix(boards): instantiate selected IP in u96v2_sbc template project
- fix(boards): instantiate selected IP in pz7030_fmc2 template project
- fix(boards): instantiate selected IP in pz7020_fmc2 template project
- fix(boards): instantiate selected IP in pz7015_fmc2 template project
- fix(boards): instantiate selected IP in pz7010_fmc2 template project
- fix(boards): instantiate selected IP in mz7020_som template project
- fix(boards): instantiate selected IP in mz7020_iocc template project
- fix(boards): instantiate selected IP in mz7010_som template project
- fix(boards): instantiate selected IP in mz7010_iocc template project
- fix(boards): instantiate selected IP in kv260 template project
- fix(boards): instantiate selected IP in kr260 template project
- fix(boards): instantiate selected IP in k24_iocc template project
- fix(template): instantiate ip.list cores and AXI interconnects in the template BD
- feat(ip): package every implemented catalog core as a usable IP-XACT core
- feat(boards): add built template project for zub1cg_sbc
- feat(boards): add built template project for uz7ev_evcc
- feat(boards): add built template project for uz3eg_pciec
- feat(boards): add built template project for uz3eg_iocc
- feat(boards): add built template project for pz7030_fmc2
- feat(boards): add built template project for pz7020_fmc2
- feat(boards): add built template project for pz7015_fmc2
- feat(boards): add built template project for pz7010_fmc2
- feat(boards): add built template project for mz7020_som
- feat(boards): add built template project for mz7020_iocc
- feat(boards): add built template project for mz7010_som
- feat(boards): add built template project for mz7010_iocc
- feat(boards): add built template project for kv260
- feat(boards): add built template project for kr260
- feat(boards): add built template project for k24_iocc
- feat(projects): add built template project for u96v2_sbc
- fix(project): fix zion routing, migrated shipping, interface deps and template validation
- chore(gitignore): ignore Python bytecode
- feat(project): add board registry and template-project flow for any board and any IP
- fix(ip): declare Zynq UltraScale+ support in every packaging script and component
- feat(ip): add portable C firmware drivers and register maps for every core
- chore(checks,docs): strengthen static validation and refresh documentation
- fix(hdl-projects): fix clean paths, Vitis typos, guards and orphan files
- fix(ip): repair catalog metadata/packaging and video RTL
- fix(build): add container/license, HDL clean/jobs, IP tooling and release targets
- fix(zion): add ZION control block, IRQ bit fix and release staging
- feat(ip): add 79 catalog scaffolds for video, DSP/AI, bus, net, IO and debug cores

## 2026-12-24

- docs(issues): record the 2024.1 end-to-end make all run
- fix(zion): fail project creation on new Vivado errors
- check-boards: validate vendored BDF references and Zion RTL files
- ci: run the static lint checks in the Basecamp pipeline

## 2026-12-23

- Write the company name as SOCCENTRIC

## 2026-12-21

- docs(readme): record the end-to-end make all result
- fix(u96v2_sbc/dualcam): use MIPI CSI-2 RX subsystem 6.0 for ZU3EG
- fix(uz7ev_evcc/hdmi_v): declare boards_folder global in custom_add_vcu
- fix(uz7ev_evcc): declare boards_folder global in custom_add_hdmi
- build(make): skip hdl projects that need an unavailable IP license
- fix(zub1cg_sbc): make the vendored bdf_root visible inside custom_import_constraints
- test(sim): run the generated XSim scripts in batch instead of launch_simulation
- build: disable WebTalk to keep batch builds from hanging
- build(make): make 'all' build every board and project
- build(hdl): vendor custom-tria board files and register them in board.repoPaths

## 2026-12-20

- README: summarize project, add Vivado block diagram, list IP catalog
- Makefile: validate and build every board/project
- Replace all VHDL with SystemVerilog ports and creative RTL names
- migrate hdl IP catalog and Vivado projects
- Improve Vivado version detection, streamline README markdown tables, remove unused GPIO tie‑off, and correct build step expectations

## 2026-12-10

- feat(scripts): opt-in VIVADO_VERSION_OVERRIDE=1 to test on other Vivado versions
- fix(create_project): fall back to kr260_som for the KR260 carrier connections
- docs(issues): record the second-pass fixes (PULLTYPE, KV260 carrier, clean)
- fix(make): clean up all Vivado scratch patterns, not just four
- fix(create_project): try carrier board-part name candidates for the KV260
- fix(constraints): use PULLTYPE PULLDOWN; PULLDOWN is not a valid XDC property

## 2026-12-09

- docs(issues): close out the review with per-issue commits and follow-ups
- test(sim): add a self-checking testbench for the input synchronizer
- chore(gitignore): drop the stray NA/ entry and ignore build artifacts
- docs(readme): bring the feature table, commands and limitations up to date
- fix(make): parse the Vivado version robustly, add FORCE and a lint target
- feat(build): publish a .bit.bin alongside the .bit and .xsa
- fix(build): reset impl_1, gate on the bitstream step, harden the timing check
- docs(address-map): fix the stale node addresses and document the INTC registers
- fix(bd,docs): move the reference peripherals off the contended 0xA000_0000 window
- feat(rtl): synchronize the asynchronous PMOD inputs into pl_clk0
- fix(bd): tie off the unused gpio_io_i and drop the single-input xlconcat
- fix(bd): fail the run when the block design does not validate
- refactor(scripts): add shared vivado_common.tcl helper library
- docs(constraints): record the verified KV260 PMOD pin mapping and its sources
- fix(constraints): move shared PMOD constraints into pmod_common.xdc
- fix(create_project): prefer carrier-aware Kria SOM board part, harden part selection
- docs: add issues.md tracking the repository review findings

## 2026-12-07

- Initial Zion FPGA reference design: K26 on KR260/KV260, Vivado 2025.2 (PS + AXI GPIO + AXI INTC)
