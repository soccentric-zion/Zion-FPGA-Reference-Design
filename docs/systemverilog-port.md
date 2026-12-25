# SystemVerilog RTL port

All VHDL RTL sources in the IP catalog were replaced one-to-one by SystemVerilog.
Each converted file lives in a `sv_forge/` directory beside its core metadata, keeps
the original entity/module name for drop-in compatibility, and carries the SOCCENTRIC /
Sandesh Ghimire copyright header. File and folder names were renamed to creative RTL names.

| Original VHDL source | SystemVerilog source |
|---|---|
| `ip/PWM_w_Int/hdl/vhdl/PWM_w_Int` (VHDL) | `ip/PWM_w_Int/hdl/sv_forge/pwm_pulse_sculptor.sv` |
| `ip/PWM_w_Int/hdl/vhdl/PWM_w_Int_S00_AXI` (VHDL) | `ip/PWM_w_Int/hdl/sv_forge/pwm_axi_register_bank.sv` |
| `ip/SysGen_pdm_filt_v1_0/hdl/conv_pkg` (VHDL) | `ip/SysGen_pdm_filt_v1_0/hdl/sv_forge/pdm_conversion_pkg.sv` |
| `ip/SysGen_pdm_filt_v1_0/hdl/pdm_filt` (VHDL) | `ip/SysGen_pdm_filt_v1_0/hdl/sv_forge/pdm_filter_core.sv` |
| `ip/SysGen_pdm_filt_v1_0/hdl/pdm_filt_entity_declarations` (VHDL) | `ip/SysGen_pdm_filt_v1_0/hdl/sv_forge/pdm_filter_declarations.sv` |
| `ip/SysGen_pdm_filt_v1_0/hdl/single_reg_w_init` (VHDL) | `ip/SysGen_pdm_filt_v1_0/hdl/sv_forge/single_register_initialized.sv` |
| `ip/SysGen_pdm_filt_v1_0/hdl/srl17e` (VHDL) | `ip/SysGen_pdm_filt_v1_0/hdl/sv_forge/shift_register_17.sv` |
| `ip/SysGen_pdm_filt_v1_0/hdl/srl33e` (VHDL) | `ip/SysGen_pdm_filt_v1_0/hdl/sv_forge/shift_register_33.sv` |
| `ip/SysGen_pdm_filt_v1_0/hdl/synth_reg` (VHDL) | `ip/SysGen_pdm_filt_v1_0/hdl/sv_forge/synthesizable_register.sv` |
| `ip/SysGen_pdm_filt_v1_0/hdl/synth_reg_reg` (VHDL) | `ip/SysGen_pdm_filt_v1_0/hdl/sv_forge/synthesizable_register_pair.sv` |
| `ip/SysGen_pdm_filt_v1_0/hdl/synth_reg_w_init` (VHDL) | `ip/SysGen_pdm_filt_v1_0/hdl/sv_forge/synthesizable_register_init.sv` |
| `ip/SysGen_pdm_filt_v1_0/hdl/xlclockdriver_rd` (VHDL) | `ip/SysGen_pdm_filt_v1_0/hdl/sv_forge/clock_driver_read.sv` |
| `ip/custom_hdmi_in/hdl/vhdl/custom_hdmi_in` (VHDL) | `ip/custom_hdmi_in/hdl/sv_forge/hdmi_ingress_sculptor.sv` |
| `ip/custom_hdmi_out/hdl/vhdl/adv7511_embed_syncs` (VHDL) | `ip/custom_hdmi_out/hdl/sv_forge/sync_stitcher_adv7511.sv` |
| `ip/custom_hdmi_out/hdl/vhdl/custom_hdmi_out` (VHDL) | `ip/custom_hdmi_out/hdl/sv_forge/hdmi_egress_sculptor.sv` |
| `ip/debounce/hdl/vhdl/debounce` (VHDL) | `ip/debounce/hdl/sv_forge/glitch_tamer.sv` |
| `ip/hdmi_720p/hdl/vhdl/adv7511_embed_syncs` (VHDL) | `ip/hdmi_720p/hdl/sv_forge/sync_stitcher_720p.sv` (module `hdmi_720p_embed_syncs`, renamed to avoid a duplicate module name with `custom_hdmi_out`) |
| `ip/hdmi_720p/hdl/vhdl/colour_space_conversion` (VHDL) | `ip/hdmi_720p/hdl/sv_forge/hue_alchemist.sv` |
| `ip/hdmi_720p/hdl/vhdl/convert_444_422` (VHDL) | `ip/hdmi_720p/hdl/sv_forge/chroma_compressor.sv` |
| `ip/hdmi_720p/hdl/vhdl/hdmi` (VHDL) | `ip/hdmi_720p/hdl/sv_forge/hdmi_720p_weaver.sv` |
| `ip/hdmi_720p/hdl/vhdl/hdmi_ddr_output` (VHDL) | `ip/hdmi_720p/hdl/sv_forge/double_data_rate_emitter.sv` |
| `ip/hdmi_720p/hdl/vhdl/video_generator` (VHDL) | `ip/hdmi_720p/hdl/sv_forge/raster_poet.sv` |
| `ip/led_mgr/hdl/vhdl/led_mgr` (VHDL) | `ip/led_mgr/hdl/sv_forge/lumen_conductor.sv` |
| `ip/microphone_mgr/hdl/vhdl/microphone_mgr` (VHDL) | `ip/microphone_mgr/hdl/sv_forge/audio_sentinel.sv` |
| `ip/onsemi_vita_cam/hdl/afifo_64i_16o` (VHDL) | `ip/onsemi_vita_cam/hdl/sv_forge/wide_to_narrow_fifo64.sv` |
| `ip/onsemi_vita_cam/hdl/correct_column_fpn_prnu_dsp48e` (VHDL) | `ip/onsemi_vita_cam/hdl/sv_forge/column_fpn_healer_dsp48.sv` |
| `ip/onsemi_vita_cam/hdl/crc_calc` (VHDL) | `ip/onsemi_vita_cam/hdl/sv_forge/crc_oracle_calc.sv` |
| `ip/onsemi_vita_cam/hdl/crc_check` (VHDL) | `ip/onsemi_vita_cam/hdl/sv_forge/crc_oracle_check.sv` |
| `ip/onsemi_vita_cam/hdl/crc_comp` (VHDL) | `ip/onsemi_vita_cam/hdl/sv_forge/crc_oracle_compare.sv` |
| `ip/onsemi_vita_cam/hdl/iserdes_clocks` (VHDL) | `ip/onsemi_vita_cam/hdl/sv_forge/serdes_clock_maestro.sv` |
| `ip/onsemi_vita_cam/hdl/iserdes_compare` (VHDL) | `ip/onsemi_vita_cam/hdl/sv_forge/serdes_eye_judge.sv` |
| `ip/onsemi_vita_cam/hdl/iserdes_control` (VHDL) | `ip/onsemi_vita_cam/hdl/sv_forge/serdes_sequencer.sv` |
| `ip/onsemi_vita_cam/hdl/iserdes_core` (VHDL) | `ip/onsemi_vita_cam/hdl/sv_forge/serdes_heart.sv` |
| `ip/onsemi_vita_cam/hdl/iserdes_datadeser` (VHDL) | `ip/onsemi_vita_cam/hdl/sv_forge/serdes_deserializer.sv` |
| `ip/onsemi_vita_cam/hdl/iserdes_datadeser_s6` (VHDL) | `ip/onsemi_vita_cam/hdl/sv_forge/serdes_deserializer_spartan6.sv` |
| `ip/onsemi_vita_cam/hdl/iserdes_idelayctrl` (VHDL) | `ip/onsemi_vita_cam/hdl/sv_forge/serdes_delay_calibrator.sv` |
| `ip/onsemi_vita_cam/hdl/iserdes_interface` (VHDL) | `ip/onsemi_vita_cam/hdl/sv_forge/serdes_bridge.sv` |
| `ip/onsemi_vita_cam/hdl/iserdes_interface_s6` (VHDL) | `ip/onsemi_vita_cam/hdl/sv_forge/serdes_bridge_spartan6.sv` |
| `ip/onsemi_vita_cam/hdl/iserdes_mux` (VHDL) | `ip/onsemi_vita_cam/hdl/sv_forge/serdes_crossbar.sv` |
| `ip/onsemi_vita_cam/hdl/iserdes_sync` (VHDL) | `ip/onsemi_vita_cam/hdl/sv_forge/serdes_word_aligner.sv` |
| `ip/onsemi_vita_cam/hdl/onsemi_vita_cam_core` (VHDL) | `ip/onsemi_vita_cam/hdl/sv_forge/vita_cam_core_engine.sv` |
| `ip/onsemi_vita_cam/hdl/onsemi_vita_cam_v3_1` (VHDL) | `ip/onsemi_vita_cam/hdl/sv_forge/vita_cam_top_v31.sv` |
| `ip/onsemi_vita_cam/hdl/onsemi_vita_cam_v3_1_S00_AXI` (VHDL) | `ip/onsemi_vita_cam/hdl/sv_forge/vita_cam_axi_register_bank.sv` |
| `ip/onsemi_vita_cam/hdl/pck_crc10_d10` (VHDL) | `ip/onsemi_vita_cam/hdl/sv_forge/crc10_d10_packetizer.sv` |
| `ip/onsemi_vita_cam/hdl/pck_crc8_d8` (VHDL) | `ip/onsemi_vita_cam/hdl/sv_forge/crc8_d8_packetizer.sv` |
| `ip/onsemi_vita_cam/hdl/pulse_regen` (VHDL) | `ip/onsemi_vita_cam/hdl/sv_forge/pulse_rejuvenator.sv` |
| `ip/onsemi_vita_cam/hdl/remapper` (VHDL) | `ip/onsemi_vita_cam/hdl/sv_forge/pixel_remapper.sv` |
| `ip/onsemi_vita_cam/hdl/syncchanneldecoder` (VHDL) | `ip/onsemi_vita_cam/hdl/sv_forge/sync_channel_decoder.sv` |
| `ip/onsemi_vita_cam/hdl/triggergenerator` (VHDL) | `ip/onsemi_vita_cam/hdl/sv_forge/trigger_conductor.sv` |
| `ip/onsemi_vita_cam/hdl/videosyncgen` (VHDL) | `ip/onsemi_vita_cam/hdl/sv_forge/video_sync_architect.sv` |
| `ip/onsemi_vita_spi/hdl/afifo_32` (VHDL) | `ip/onsemi_vita_spi/hdl/sv_forge/narrow_fifo32.sv` |
| `ip/onsemi_vita_spi/hdl/onsemi_vita_spi_core` (VHDL) | `ip/onsemi_vita_spi/hdl/sv_forge/vita_spi_core_engine.sv` |
| `ip/onsemi_vita_spi/hdl/onsemi_vita_spi_v3_1` (VHDL) | `ip/onsemi_vita_spi/hdl/sv_forge/vita_spi_top_v31.sv` |
| `ip/onsemi_vita_spi/hdl/onsemi_vita_spi_v3_1_S00_AXI` (VHDL) | `ip/onsemi_vita_spi/hdl/sv_forge/vita_spi_axi_register_bank.sv` |
| `ip/onsemi_vita_spi/hdl/spi_lowlevel` (VHDL) | `ip/onsemi_vita_spi/hdl/sv_forge/spi_bit_banger.sv` |
| `ip/onsemi_vita_spi/hdl/spi_seq` (VHDL) | `ip/onsemi_vita_spi/hdl/sv_forge/spi_sequence_weaver.sv` |
| `ip/onsemi_vita_spi/hdl/spi_top` (VHDL) | `ip/onsemi_vita_spi/hdl/sv_forge/spi_top_bridge.sv` |
| `ip/signal_duplication_block/signal_dup` (VHDL) | `ip/signal_duplication_block/sv_forge/echo_twin.sv` |
| `ip/spi_interface/sck_logic` (VHDL) | `ip/spi_interface/sv_forge/spi_clock_maestro.sv` |
| `ip/spi_interface/spi_interface` (VHDL) | `ip/spi_interface/sv_forge/spi_conversation_bridge.sv` |
| `ip/spi_interface/spi_rcv_shift_reg` (VHDL) | `ip/spi_interface/sv_forge/spi_receiver_snake.sv` |
| `ip/spi_interface/spi_xmit_shift_reg` (VHDL) | `ip/spi_interface/sv_forge/spi_transmitter_snake.sv` |
| `ip/spi_interface/upcnt5` (VHDL) | `ip/spi_interface/sv_forge/quinary_counter.sv` |
| `ip/v_osd_v6_0/hdl/v_osd_v6_0_vh_rfs` (VHDL, encrypted) | `ip/v_osd_v6_0/hdl/sv_forge/chromatic_overlay_v6.sv` (port-compatible shell, module `v_osd_v6_0`; no logic/cmodel) |
| `ip/vtiming_gen/hdl/vhdl/vtiming_gen` (VHDL) | `ip/vtiming_gen/hdl/sv_forge/raster_timing_architect.sv` |
| `ip/zed_ali3_controller/hdl/vhdl/clock_generator_pll_7_to_1_diff_sdr` (VHDL) | `ip/zed_ali3_controller/hdl/sv_forge/seven_to_one_clock_pll.sv` |
| `ip/zed_ali3_controller/hdl/vhdl/serdes_7_to_1_diff_sdr` (VHDL) | `ip/zed_ali3_controller/hdl/sv_forge/seven_to_one_serdes.sv` |
| `ip/zed_ali3_controller/hdl/vhdl/zed_ali3_controller` (VHDL) | `ip/zed_ali3_controller/hdl/sv_forge/ali3_controller_top.sv` |
| `ip/zed_hdmi_out/hdl/vhdl/zed_hdmi_out` (VHDL) | `ip/zed_hdmi_out/hdl/sv_forge/zed_hdmi_egress.sv` |
