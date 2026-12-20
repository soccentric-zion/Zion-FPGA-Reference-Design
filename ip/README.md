# IP catalog

This directory is the reusable IP catalog. Each subdirectory is a self-contained
core migrated from the hdl tree; nothing here references a board or a project.

## RTL layout

SystemVerilog RTL lives under each core's `hdl/sv_forge/` (or `sv_forge/`
for plain-RTL cores). The original VHDL sources were replaced one-to-one with
creative file names; module names are kept stable for IP integration.

## Rules

- A project selects IP explicitly in `projects/<project>/ip.list` (or
  `projects/<board>/<variant>/ip.list` for migrated hdl designs).
- Only the IP named in that manifest is added to the Vivado project.
- Adding an IP to this catalog must not change any existing project.
- Do not add generated build output (`products/`, Vivado projects, logs) here.
- Keep IP packaging Tcl and metadata with the core so it can be repackaged
  independently (`scripts/makeip.tcl`).

## Cores

| Directory | Type | Notes |
|---|---|---|
| `cam_interface` | packaged custom IP | MT9M114 camera interface |
| `custom_hdmi_in` | packaged custom IP | custom HDMI input |
| `custom_hdmi_out` | packaged custom IP | custom HDMI output |
| `debounce` | packaging Tcl + RTL | input debounce |
| `hdmi_720p` | packaging Tcl + RTL | 720p HDMI |
| `interfaces` | IP-XACT interface metadata | shared interface definitions |
| `led_mgr` | packaging Tcl + RTL | LED manager |
| `microphone_mgr` | packaging Tcl + RTL | microphone manager |
| `microphone_PDM` | packaged SysGen IP | PDM microphone filter; Simulink model/generated captures excluded |
| `onsemi_vita_cam` | packaged custom IP | ON Semiconductor VITA camera |
| `onsemi_vita_spi` | packaged custom IP | ON Semiconductor VITA SPI |
| `PWM_w_Int` | packaged custom IP | PWM with interrupt; used by `u96v2_sbc/base` |
| `signal_duplication_block` | plain SystemVerilog | signal duplicator |
| `spi_interface` | packaging Tcl + RTL | SPI interface |
| `SysGen_pdm_filt_v1_0` | packaged SysGen IP | PDM filter; Simulink model/generated captures excluded |
| `tcm_receiver` | packaged custom IP | TCM receiver |
| `v_osd_v6_0` | packaged/logicore IP | OSD; licensed cmodel binaries excluded |
| `vtiming_gen` | packaging Tcl + RTL | video timing generator |
| `xilinx.com_user_alpha_control_1.0` | packaged custom IP | alpha control |
| `xilinx.com_user_Subset_1.0` | packaged custom IP | subset block |
| `xilinx_pcie_2_1_ep_7x` | vendor IP sources | PCIe endpoint 7-series; check license/regeneration |
| `zed_ali3_controller` | packaging Tcl + RTL | Zed ALI3 controller |
| `zed_hdmi_out` | packaged custom IP | Zed HDMI output |

## Provenance and licensing

These cores came from the hdl tree, which had no git history. Review the license
terms of each third-party or licensed core before redistributing it. Generated
products, Vivado logs, Simulink capture CSVs/models, the `zed_hdmi_out_0`
generated example, and the licensed `v_osd_v6_0` cmodel binaries were excluded
from the import.
