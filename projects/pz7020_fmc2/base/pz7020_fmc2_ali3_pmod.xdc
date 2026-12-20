set_property PACKAGE_PIN V8   [get_ports ali3_video_ali_rst_n];  # JA4-5_P
set_property PACKAGE_PIN U7   [get_ports ali3_video_ali_clk_p];  # JA0-1_P
set_property PACKAGE_PIN V7   [get_ports ali3_video_ali_clk_n];  # JA0-1_N
set_property PACKAGE_PIN Y9   [get_ports {ali3_video_ali_data_p[0]}];  # JB0-1_P
set_property PACKAGE_PIN Y8   [get_ports {ali3_video_ali_data_n[0]}];  # JB0-1_N
set_property PACKAGE_PIN W10  [get_ports {ali3_video_ali_data_p[1]}];  # JB2-3_P
set_property PACKAGE_PIN W9   [get_ports {ali3_video_ali_data_n[1]}];  # JB2-3_N
set_property PACKAGE_PIN U9   [get_ports {ali3_video_ali_data_p[2]}];  # JB4-5_P
set_property PACKAGE_PIN U8   [get_ports {ali3_video_ali_data_n[2]}];  # JB4-5_N
set_property PACKAGE_PIN W11  [get_ports {ali3_video_ali_data_p[3]}];  # JB6-7_P
set_property PACKAGE_PIN Y11  [get_ports {ali3_video_ali_data_n[3]}];  # JB6-7_N
set_property PACKAGE_PIN W8   [get_ports ali3_touch_irq];  # JA4-5_N
set_property PACKAGE_PIN T5   [get_ports ali3_iic_scl_io];  # JA6-7_P
set_property PACKAGE_PIN U5   [get_ports ali3_iic_sda_io];  # JA6-7_N

# Assign these I/Os to 3.3V to match the fixed 3.3V power Bank 13.

set_property IOSTANDARD LVCMOS33 [get_ports ali3_video_ali_rst_n*];
set_property IOSTANDARD TMDS_33  [get_ports ali3_video_ali_clk*];
set_property IOSTANDARD TMDS_33  [get_ports ali3_video_ali_data*];
set_property IOSTANDARD LVCMOS33 [get_ports ali3_touch_irq*];
set_property IOSTANDARD LVCMOS33 [get_ports ali3_iic*];
