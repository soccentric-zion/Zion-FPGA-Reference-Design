# create_project.tcl — template project template for board pz7015_fmc2.
#
# This file documents the generated project. The actual Vivado flow is driven
# from the repository root so it can use the shared board registry, IP catalog
# and firmware packaging:
#
#   make project BOARD=pz7015_fmc2 PROJECT=template
#   make bitstream BOARD=pz7015_fmc2 PROJECT=template
#   make add-ip BOARD=pz7015_fmc2 PROJECT=template IPS="led_mgr debounce"
#   make ship BOARD=pz7015_fmc2 PROJECT=template
#
# The project is defined by project.meta (board/part/family), bd.tcl (block
# design template), constraints.xdc and ip.list (catalog IP selection).
puts "INFO: template project pz7015_fmc2/template — use 'make project BOARD=pz7015_fmc2 PROJECT=template' from the repository root"
