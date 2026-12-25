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
| `adc_dac_spi_bridge` | packaging Tcl + RTL | scaffold; custom RTL pending |
| `audio_formatter` | packaging Tcl + RTL | scaffold; AMD Audio Formatter integration pending |
| `aurora_8b10b_64b66b` | packaging Tcl + RTL | scaffold; AMD Aurora 8B/10B / 64B/66B integration pending (licensed IP) |
| `axi_bram_ctrl` | packaging Tcl + RTL | scaffold; AMD AXI BRAM Controller integration pending |
| `axi_can` | packaging Tcl + RTL | scaffold; AMD AXI CAN integration pending |
| `axi_cdma` | packaging Tcl + RTL | scaffold; AMD AXI CDMA / DataMover integration pending |
| `axi_clock_converter` | packaging Tcl + RTL | scaffold; AMD AXI Clock Converter integration pending |
| `axi_data_width_converter` | packaging Tcl + RTL | scaffold; AMD AXI Data Width Converter integration pending |
| `axi_dma` | packaging Tcl + RTL | scaffold; AMD AXI DMA integration pending |
| `axi_ecc` | packaging Tcl + RTL | scaffold; AMD AXI ECC integration pending |
| `axi_ethernet` | packaging Tcl + RTL | scaffold; AMD AXI Ethernet integration pending |
| `axi_ethernet_1g_pcs_pma` | packaging Tcl + RTL | scaffold; AMD AXI Ethernet PCS/PMA integration pending |
| `axi_gpio` | packaging Tcl + RTL | scaffold; AMD AXI GPIO integration pending |
| `axi_i2s` | packaging Tcl + RTL | scaffold; AMD AXI I2S integration pending |
| `axi_iic` | packaging Tcl + RTL | scaffold; AMD AXI IIC integration pending |
| `axi_intc` | packaging Tcl + RTL | scaffold; AMD AXI Interrupt Controller integration pending |
| `axi_interconnect` | packaging Tcl + RTL | scaffold; AMD AXI Interconnect integration pending |
| `axi_performance_monitor` | packaging Tcl + RTL | scaffold; AMD AXI Performance Monitor integration pending |
| `axi_protocol_converter` | packaging Tcl + RTL | scaffold; AMD AXI Protocol Converter integration pending |
| `axi_quad_spi` | packaging Tcl + RTL | scaffold; AMD AXI Quad SPI integration pending |
| `axi_register_slice` | packaging Tcl + RTL | scaffold; AMD AXI Register Slice integration pending |
| `axi_smartconnect` | packaging Tcl + RTL | scaffold; AMD AXI SmartConnect integration pending |
| `axi_timer` | packaging Tcl + RTL | scaffold; AMD AXI Timer integration pending |
| `axi_traffic_gen` | packaging Tcl + RTL | scaffold; AMD AXI Traffic Generator integration pending |
| `axi_uart16550` | packaging Tcl + RTL | scaffold; AMD AXI UART 16550 integration pending |
| `axi_uartlite` | packaging Tcl + RTL | scaffold; AMD AXI UARTLite integration pending |
| `axi_vdma` | packaging Tcl + RTL | scaffold; AMD AXI VDMA integration pending |
| `axi_watchdog` | packaging Tcl + RTL | scaffold; AMD AXI Watchdog Timer integration pending |
| `axis_broadcast` | packaging Tcl + RTL | scaffold; AMD AXI4-Stream Broadcast integration pending |
| `axis_combiner` | packaging Tcl + RTL | scaffold; AMD AXI4-Stream Combiner integration pending |
| `axis_fft` | packaging Tcl + RTL | scaffold; AMD AXI4-Stream FFT integration pending |
| `axis_fifo` | packaging Tcl + RTL | scaffold; AMD AXI4-Stream FIFO integration pending |
| `axis_switch` | packaging Tcl + RTL | scaffold; AMD AXI4-Stream Switch integration pending |
| `axis_to_video_out` | packaging Tcl + RTL | scaffold; AMD AXI4-Stream to Video Out integration pending |
| `block_memory_gen` | packaging Tcl + RTL | scaffold; AMD Block Memory Generator integration pending |
| `cam_interface` | packaged custom IP | MT9M114 camera interface |
| `cic_compiler` | packaging Tcl + RTL | scaffold; AMD CIC Compiler integration pending |
| `clocking_wizard` | packaging Tcl + RTL | scaffold; AMD Clocking Wizard integration pending |
| `color_space_converter` | packaging Tcl + RTL | scaffold; AMD Color Space Converter integration pending |
| `complex_multiplier` | packaging Tcl + RTL | scaffold; AMD Complex Multiplier integration pending |
| `cordic` | packaging Tcl + RTL | scaffold; AMD CORDIC integration pending |
| `crypto_aes_gcm_sha` | packaging Tcl + RTL | scaffold; AMD Crypto AES-GCM/SHA integration pending |
| `custom_hdmi_in` | packaged custom IP | custom HDMI input |
| `custom_hdmi_out` | packaged custom IP | custom HDMI output |
| `dds_compiler` | packaging Tcl + RTL | scaffold; AMD DDS Compiler integration pending |
| `debounce` | packaging Tcl + RTL | input debounce |
| `displayport_tx` | packaging Tcl + RTL | scaffold; AMD DisplayPort TX Subsystem integration pending (licensed IP) |
| `ethernet_10g_25g` | packaging Tcl + RTL | scaffold; AMD 10G/25G Ethernet integration pending (licensed IP) |
| `fifo_generator` | packaging Tcl + RTL | scaffold; AMD FIFO Generator integration pending |
| `fir_compiler` | packaging Tcl + RTL | scaffold; AMD FIR Compiler integration pending |
| `floating_point` | packaging Tcl + RTL | scaffold; AMD Floating Point IP integration pending |
| `gamma_3d_lut` | packaging Tcl + RTL | scaffold; custom RTL pending |
| `hdmi_720p` | packaging Tcl + RTL | 720p HDMI |
| `hdmi_rx_subsystem` | packaging Tcl + RTL | scaffold; AMD HDMI 1.4 RX Subsystem integration pending (licensed IP) |
| `hdmi_tx_subsystem` | packaging Tcl + RTL | scaffold; AMD HDMI 1.4 TX Subsystem integration pending (licensed IP) |
| `i2s_txrx` | packaging Tcl + RTL | scaffold; AMD I2S Transmitter/Receiver integration pending |
| `industrial_tsn_fieldbus` | packaging Tcl + RTL | scaffold; custom RTL pending |
| `interfaces` | IP-XACT interface metadata | shared interface definitions; see Interfaces below |
| `isp_pipeline` | packaging Tcl + RTL | scaffold; custom RTL pending |
| `jpeg_codec` | packaging Tcl + RTL | scaffold; custom RTL pending |
| `jtag_to_axi` | packaging Tcl + RTL | scaffold; AMD JTAG-to-AXI Master integration pending |
| `led_mgr` | packaging Tcl + RTL | LED manager |
| `microphone_mgr` | packaging Tcl + RTL | microphone manager |
| `mig_ddr4` | packaging Tcl + RTL | scaffold; AMD MIG DDR4 integration pending |
| `mipi_csi2_rx` | packaging Tcl + RTL | scaffold; AMD MIPI CSI-2 RX Subsystem integration pending |
| `mipi_dphy` | packaging Tcl + RTL | scaffold; AMD MIPI D-PHY integration pending |
| `mipi_dsi_tx` | packaging Tcl + RTL | scaffold; AMD MIPI DSI TX Subsystem integration pending |
| `nvme_host_ctrl` | packaging Tcl + RTL | scaffold; custom RTL pending |
| `onsemi_vita_cam` | packaged custom IP | ON Semiconductor VITA camera |
| `onsemi_vita_spi` | packaged custom IP | ON Semiconductor VITA SPI |
| `pdm_mic_frontend` | packaging Tcl + RTL | scaffold; custom RTL pending |
| `pwm_multi_channel` | packaging Tcl + RTL | scaffold; custom RTL pending |
| `PWM_w_Int` | packaged custom IP | PWM with interrupt; used by `u96v2_sbc/base` |
| `quadrature_encoder` | packaging Tcl + RTL | scaffold; custom RTL pending |
| `safety_ecc_lockstep` | packaging Tcl + RTL | scaffold; custom RTL pending |
| `signal_duplication_block` | plain SystemVerilog | signal duplicator |
| `spi_interface` | packaging Tcl + RTL | SPI interface |
| `SysGen_pdm_filt_v1_0` | packaged SysGen IP | PDM filter; Simulink model/generated captures excluded |
| `sysmgmt_wizard` | packaging Tcl + RTL | scaffold; AMD System Management Wizard integration pending |
| `sysmon_xadc` | packaging Tcl + RTL | scaffold; AMD SysMon / XADC integration pending |
| `system_ila` | packaging Tcl + RTL | scaffold; AMD System ILA integration pending |
| `tcm_receiver` | packaged custom IP | TCM receiver |
| `trng_puf` | packaging Tcl + RTL | scaffold; custom RTL pending |
| `usb_device_controller` | packaging Tcl + RTL | scaffold; AMD USB Device Controller integration pending |
| `v_osd_v6_0` | packaged/logicore IP | OSD port-compatible black-box shell (`v_osd_v6_0`); no logic, licensed cmodel binaries absent |
| `video_in_to_axis` | packaging Tcl + RTL | scaffold; AMD Video In to AXI4-Stream integration pending |
| `video_test_pattern_gen` | packaging Tcl + RTL | scaffold; AMD Video Test Pattern Generator integration pending |
| `video_timing_controller` | packaging Tcl + RTL | scaffold; AMD Video Timing Controller integration pending |
| `vio` | packaging Tcl + RTL | scaffold; AMD Virtual I/O integration pending |
| `vitis_ai_dpu_b3136_b1024` | packaging Tcl + RTL | scaffold; AMD Vitis AI DPU B3136/B1024 integration pending |
| `vitis_ai_dpu_b4096` | packaging Tcl + RTL | scaffold; AMD Vitis AI DPU B4096 integration pending |
| `vitis_vision_accel` | packaging Tcl + RTL | scaffold; Vitis HLS accelerator pending |
| `vpss` | packaging Tcl + RTL | scaffold; AMD Video Processing Subsystem integration pending |
| `vtiming_gen` | packaging Tcl + RTL | video timing generator |
| `xdma_pcie` | packaging Tcl + RTL | scaffold; AMD XDMA PCIe integration pending (licensed IP) |
| `xilinx.com_user_alpha_control_1.0` | packaged custom IP | alpha control |
| `xilinx.com_user_Subset_1.0` | packaged custom IP | subset block |
| `xilinx_pcie_2_1_ep_7x` | vendor IP sources | PCIe endpoint 7-series; check license/regeneration |
| `zed_ali3_controller` | packaging Tcl + RTL | Zed ALI3 controller |
| `zed_hdmi_out` | packaged custom IP | Zed HDMI output |
| `zynqmp_ps_pcie` | packaging Tcl + RTL | scaffold; hard PS IP reference only |

## Scaffold entries

The catalog also contains 79 catalog scaffolds (entries whose Notes start with
`scaffold;`), kept in the same layout as the implemented cores: a packaging Tcl
(`ip/<name>/<name>.tcl`), a placeholder SystemVerilog module
(`ip/<name>/hdl/sv_forge/<name>_core.sv`) and a utility logo. They reserve the
catalog names for the video, DSP/AI, interconnect, networking, audio/sensor and
debug/system blocks listed in the [Cores](#cores) table.

- Scaffolds are **not** implementations: the RTL only has `clk`/`resetn` and
  must be replaced (custom cores) or wrapped from the AMD Vivado IP catalog
  (AMD cores, including the licensed HDMI/DisplayPort/10G/Aurora/XDMA entries).
- Do not add a scaffold to a project's `ip.list` until its RTL is real;
  `scripts/ip_common.tcl` treats a directory without `component.xml` as plain
  RTL and would add the placeholder module to `sources_1`.
- Re-run `python3 scripts/check_ip.py` after editing or replacing a scaffold.

## Unavailable cores

- `microphone_PDM` was removed from the catalog. Its `component.xml` packaged a
generated SysGen block-design wrapper whose files lived under `products/`; those
generated products were excluded from the import, so no usable tracked sources
remain. Use `SysGen_pdm_filt_v1_0` (module `pdm_filt`, ports `pdm_in`, `clk`,
`audio_ce`, `audio_out`) instead.

## Interfaces (`ip/interfaces`)

`ip/interfaces` contains only IP-XACT bus/abstraction definitions (`custom_ali3`,
`custom_hdmi`, `onsemi_vita_cam`, `onsemi_vita_spi`, `SF_SM_Master_Bus` and their
`_rtl` variants). A project that consumes a catalog core referencing these
interfaces lists `interfaces` alongside the core in its `ip.list`;
`scripts/ip_common.tcl` (`vz_apply_project_ips`) recognizes an XML-only interface
directory and adds it to the project's `ip_repo_paths` (appending to any paths
already configured).

## RTL notes

- `custom_hdmi_in` and `zed_hdmi_out` support `C_DATA_WIDTH == 16`; other widths
  are tied to zero (the package parameter defaults to 16). `custom_hdmi_out`
  also expects `C_DATA_WIDTH == 16` for its video path. Use 16-bit.
- `custom_hdmi_in/hdl/sv_forge/hdmi_ingress_sculptor.sv` now checks `video_d1`
  (not `video_d2` twice) in the CCIR656 end-of-inactive-video decode, matching
  the other sync-code checks.
- `debounce/hdl/sv_forge/glitch_tamer.sv` samples `signal_in` directly into its
  shift register without a 2-FF synchronizer; add an external synchronizer if
  `signal_in` is asynchronous to `clk`.
- These ported cores have no simulation regression tests in this repository;
  verify behaviour in Vivado/XSim before relying on them.

## Firmware C drivers (`src/`)

Every catalog core (including scaffolds and `interfaces`) carries a self-contained
C driver under `ip/<core>/src/` so the same code can be dropped into RPU bare-metal
firmware and APU/Linux applications:

- `reg_map.h` — the core register map: block size, register offsets, bit-field
  shift/mask macros, and (where the core has an AXI4-Lite register interface) a
  packed `volatile uint32_t` register struct. Cores without an MMIO interface state
  `ZION_<CORE>_HAS_MMIO 0u` and document why; scaffolds set `IS_SCAFFOLD 1u` until
  real RTL/register definitions replace them.
- `<core>.h` — driver instance type and API declarations (`zion_<core>_init`,
  bounds/alignment-checked raw `read_reg`/`write_reg`/`reg_modify` helpers for MMIO
  cores, and core-specific accessors where the register fields are known). The
  header/source filename is the lower-case, underscore-sanitised core name (for
  example `pwm_w_int.h` for `PWM_w_Int` and
  `xilinx_com_user_alpha_control_1_0.h` for
  `xilinx.com_user_alpha_control_1.0`).
- `<core>.c` — portable C99 implementation with no libc or Xilinx BSP dependency.

Both RPU and APU applications use the same API: the RPU passes the PL physical
address, while the APU passes the virtual address returned by `mmap()`/UIO for the
same block. Copy `ip/<core>/src/` into the firmware tree; each directory is
self-contained and includes `reg_map.h` locally. `python3 scripts/check_ip.py`
(and therefore `make lint`) verifies that all three files exist and compiles every
driver with `-std=c11 -Wall -Wextra -Werror` (C99-compatible sources; C11 enables
the register-layout `_Static_assert` guards) when a host C compiler is available.

## Static validation

Run the catalog checker from the repository root:

```sh
python3 scripts/check_ip.py
```

It verifies `component.xml` file references, packaging Tcl `file_list`/top
modules and logo paths, duplicate module/package declarations, and that every
directory in the [Cores](#cores) table exists. It exits non-zero on errors and
is run by `make lint` (`make ip-check` runs it standalone).

## Provenance and licensing

These cores came from the hdl tree, which had no git history. Review the license
terms of each third-party or licensed core before redistributing it. Generated
products, Vivado logs, Simulink capture CSVs/models, the `zed_hdmi_out_0`
generated example, the licensed `v_osd_v6_0` cmodel binaries, and the broken
`microphone_PDM` wrapper package were excluded from the import.
