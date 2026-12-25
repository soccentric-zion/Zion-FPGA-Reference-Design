# create_project.tcl — template project @PROJECT@ for board @BOARD@.
#
# This file documents the generated project. The actual Vivado flow is driven
# from the repository root so it can use the shared board registry, IP catalog
# and firmware packaging:
#
#   make project BOARD=@BOARD@ PROJECT=@PROJECT@
#   make bitstream BOARD=@BOARD@ PROJECT=@PROJECT@
#   make add-ip BOARD=@BOARD@ PROJECT=@PROJECT@ IPS="led_mgr debounce"
#   make ship BOARD=@BOARD@ PROJECT=@PROJECT@
#
# The project is defined by project.meta (board/part/family), bd.tcl (block
# design template), constraints.xdc and ip.list (catalog IP selection).
puts "INFO: template project @BOARD@/@PROJECT@ — use 'make project BOARD=@BOARD@ PROJECT=@PROJECT@' from the repository root"
