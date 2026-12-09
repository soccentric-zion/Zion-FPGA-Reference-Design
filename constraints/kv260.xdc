# kv260.xdc — board-specific constraints for the KV260 carrier.
#
# The PMOD pin map, I/O standards and false paths are shared with the KR260 and
# live in constraints/pmod_common.xdc, which create_project.tcl adds to
# constrs_1 first. Anything set here overrides it for the KV260 only.
#
# Nothing KV260-specific is needed yet. The shared PMOD assignment is verified
# against AMD's published KV260 constraints (see pmod_common.xdc).
