# create_project.tcl — template project template for board mz7020_iocc.
#
# This file documents the generated project. The actual Vivado flow is driven
# from the repository root so it can use the shared board registry, IP catalog
# and firmware packaging:
#
#   make project BOARD=mz7020_iocc PROJECT=template
#   make bitstream BOARD=mz7020_iocc PROJECT=template
#   make add-ip BOARD=mz7020_iocc PROJECT=template IPS="led_mgr debounce"
#   make ship BOARD=mz7020_iocc PROJECT=template
#
# The project is defined by project.meta (board/part/family), bd.tcl (block
# design template), constraints.xdc and ip.list (catalog IP selection).
puts "INFO: template project mz7020_iocc/template — use 'make project BOARD=mz7020_iocc PROJECT=template' from the repository root"
