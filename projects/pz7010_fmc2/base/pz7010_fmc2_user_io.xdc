set_property PACKAGE_PIN U13  [get_ports {emio_user_tri_io[0]}];  # "PL_LED1"
set_property PACKAGE_PIN V6   [get_ports {emio_user_tri_io[1]}];  # "PL_LED2"
set_property PACKAGE_PIN W6   [get_ports {emio_user_tri_io[2]}];  # "PL_LED3"
set_property PACKAGE_PIN Y12  [get_ports {emio_user_tri_io[3]}];  # "PL_LED4"

# User PL Push Buttons which are on the VADJ powered Bank 34 and Bank 13
set_property PACKAGE_PIN V13  [get_ports {emio_user_tri_io[4]}];  # "PL_PB1"
set_property PACKAGE_PIN V5   [get_ports {emio_user_tri_io[5]}];  # "PL_PB2"
set_property PACKAGE_PIN Y13  [get_ports {emio_user_tri_io[6]}];  # "PL_PB3"
set_property PACKAGE_PIN V11  [get_ports {emio_user_tri_io[7]}];  # "PL_PB4"
set_property PACKAGE_PIN V10  [get_ports {emio_user_tri_io[8]}];  # "PL_PB5"

set_property IOSTANDARD LVCMOS33 [get_ports emio_user_tri_io*];
