set_property PACKAGE_PIN G3   [get_ports {emio_user_tri_io[0]}];  # "PL_LED1"
set_property PACKAGE_PIN AA19 [get_ports {emio_user_tri_io[1]}];  # "PL_LED2"
set_property PACKAGE_PIN AA20 [get_ports {emio_user_tri_io[2]}];  # "PL_LED3"
set_property PACKAGE_PIN AB21 [get_ports {emio_user_tri_io[3]}];  # "PL_LED4"

# User PL Push Buttons which are on the VADJ powered Bank 34 and Bank 13
set_property PACKAGE_PIN G2   [get_ports {emio_user_tri_io[4]}];  # "PL_PB1"
set_property PACKAGE_PIN T16  [get_ports {emio_user_tri_io[5]}];  # "PL_PB2"
set_property PACKAGE_PIN AB22 [get_ports {emio_user_tri_io[6]}];  # "PL_PB3"
set_property PACKAGE_PIN AB18 [get_ports {emio_user_tri_io[7]}];  # "PL_PB4"
set_property PACKAGE_PIN AB19 [get_ports {emio_user_tri_io[8]}];  # "PL_PB5"

set_property IOSTANDARD LVCMOS33 [get_ports emio_user_tri_io*];
