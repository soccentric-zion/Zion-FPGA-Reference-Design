# create_project.tcl — template project template for board uz7ev_evcc.
#
# This file documents the generated project. The actual Vivado flow is driven
# from the repository root so it can use the shared board registry, IP catalog
# and firmware packaging:
#
#   make project BOARD=uz7ev_evcc PROJECT=template
#   make bitstream BOARD=uz7ev_evcc PROJECT=template
#   make add-ip BOARD=uz7ev_evcc PROJECT=template IPS="led_mgr debounce"
#   make ship BOARD=uz7ev_evcc PROJECT=template
#
# The project is defined by project.meta (board/part/family), bd.tcl (block
# design template), constraints.xdc and ip.list (catalog IP selection).
puts "INFO: template project uz7ev_evcc/template — use 'make project BOARD=uz7ev_evcc PROJECT=template' from the repository root"
