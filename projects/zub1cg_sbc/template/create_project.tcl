# create_project.tcl — template project template for board zub1cg_sbc.
#
# This file documents the generated project. The actual Vivado flow is driven
# from the repository root so it can use the shared board registry, IP catalog
# and firmware packaging:
#
#   make project BOARD=zub1cg_sbc PROJECT=template
#   make bitstream BOARD=zub1cg_sbc PROJECT=template
#   make add-ip BOARD=zub1cg_sbc PROJECT=template IPS="led_mgr debounce"
#   make ship BOARD=zub1cg_sbc PROJECT=template
#
# The project is defined by project.meta (board/part/family), bd.tcl (block
# design template), constraints.xdc and ip.list (catalog IP selection).
puts "INFO: template project zub1cg_sbc/template — use 'make project BOARD=zub1cg_sbc PROJECT=template' from the repository root"
