# create_project.tcl — template project template for board u96v2_sbc.
#
# This file documents the generated project. The actual Vivado flow is driven
# from the repository root so it can use the shared board registry, IP catalog
# and firmware packaging:
#
#   make project BOARD=u96v2_sbc PROJECT=template
#   make bitstream BOARD=u96v2_sbc PROJECT=template
#   make add-ip BOARD=u96v2_sbc PROJECT=template IPS="led_mgr debounce"
#   make ship BOARD=u96v2_sbc PROJECT=template
#
# The project is defined by project.meta (board/part/family), bd.tcl (block
# design template), constraints.xdc and ip.list (catalog IP selection).
puts "INFO: template project u96v2_sbc/template — use 'make project BOARD=u96v2_sbc PROJECT=template' from the repository root"
