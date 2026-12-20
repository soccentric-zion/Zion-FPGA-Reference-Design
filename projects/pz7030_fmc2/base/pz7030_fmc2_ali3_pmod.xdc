set_property PACKAGE_PIN U19  [get_ports ali3_video_ali_rst_n];  # JA4-5_P
set_property PACKAGE_PIN AA14 [get_ports ali3_video_ali_clk_p];  # JA0-1_P
set_property PACKAGE_PIN AA15 [get_ports ali3_video_ali_clk_n];  # JA0-1_N
set_property PACKAGE_PIN AA16 [get_ports {ali3_video_ali_data_p[0]}];  # JB0-1_P
set_property PACKAGE_PIN AA17 [get_ports {ali3_video_ali_data_n[0]}];  # JB0-1_N
set_property PACKAGE_PIN AA11 [get_ports {ali3_video_ali_data_p[1]}];  # JB2-3_P
set_property PACKAGE_PIN AB11 [get_ports {ali3_video_ali_data_n[1]}];  # JB2-3_N
set_property PACKAGE_PIN Y12  [get_ports {ali3_video_ali_data_p[2]}];  # JB4-5_P
set_property PACKAGE_PIN Y13  [get_ports {ali3_video_ali_data_n[2]}];  # JB4-5_N
set_property PACKAGE_PIN V11  [get_ports {ali3_video_ali_data_p[3]}];  # JB6-7_P
set_property PACKAGE_PIN W11  [get_ports {ali3_video_ali_data_n[3]}];  # JB6-7_N
set_property PACKAGE_PIN V19  [get_ports ali3_touch_irq];  # JA4-5_N
set_property PACKAGE_PIN V18  [get_ports ali3_iic_scl_io];  # JA6-7_P
set_property PACKAGE_PIN W18  [get_ports ali3_iic_sda_io];  # JA6-7_N


# ALI3 (Custom LCD Interface) Interface on PMOD-ALI3 option on the 3.3V fixed
# power Bank 13 JZ and JA Pmod pair.

#set_property PACKAGE_PIN V16  [get_ports ali3_video_ali_rst_n];  # JZ4-5_P
#set_property PACKAGE_PIN R17  [get_ports ali3_video_ali_clk_p];  # JZ0-1_P
#set_property PACKAGE_PIN T17  [get_ports ali3_video_ali_clk_n];  # JZ0-1_N
#set_property PACKAGE_PIN AA14 [get_ports {ali3_video_ali_data_p[0]}];  # JA0-1_P
#set_property PACKAGE_PIN AA15 [get_ports {ali3_video_ali_data_n[0]}];  # JA0-1_N
#set_property PACKAGE_PIN Y14  [get_ports {ali3_video_ali_data_p[1]}];  # JA2-3_P
#set_property PACKAGE_PIN Y15  [get_ports {ali3_video_ali_data_n[1]}];  # JA2-3_N
#set_property PACKAGE_PIN U19  [get_ports {ali3_video_ali_data_p[2]}];  # JA4-5_P
#set_property PACKAGE_PIN V19  [get_ports {ali3_video_ali_data_n[2]}];  # JA4-5_N
#set_property PACKAGE_PIN V11  [get_ports {ali3_video_ali_data_p[3]}];  # JA6-7_P
#set_property PACKAGE_PIN W11  [get_ports {ali3_video_ali_data_n[3]}];  # JA6-7_N
#set_property PACKAGE_PIN W16  [get_ports ali3_touch_irq];  # JZ4-5_N
#set_property PACKAGE_PIN V15  [get_ports ali3_iic_scl_io];  # JZ6-7_P
#set_property PACKAGE_PIN W15  [get_ports ali3_iic_sda_io];  # JZ6-7_N

# Assign these I/Os to 3.3V to match the fixed 3.3V power Bank 13.

set_property IOSTANDARD LVCMOS33 [get_ports ali3_video_ali_rst_n*];
set_property IOSTANDARD TMDS_33  [get_ports ali3_video_ali_clk*];
set_property IOSTANDARD TMDS_33  [get_ports ali3_video_ali_data*];
set_property IOSTANDARD LVCMOS33 [get_ports ali3_touch_irq*];
set_property IOSTANDARD LVCMOS33 [get_ports ali3_iic*];
