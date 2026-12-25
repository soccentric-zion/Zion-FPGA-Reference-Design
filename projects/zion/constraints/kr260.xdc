# kr260.xdc — board-specific constraints for the KR260 carrier.
#
# The PMOD pin map, I/O standards and false paths are shared with the KV260 and
# live in constraints/pmod_common.xdc, which create_project.tcl adds to
# constrs_1 first. Anything set here overrides it for the KR260 only.
#
# WARNING: the KR260 is currently built with the KV260 PMOD1 pin assignment from
# pmod_common.xdc. That is an ASSUMPTION, not a verified mapping: it assumes
# KR260 PMOD1 exposes the same SOM240_1 bank-45 signals as the KV260 PMOD J2.
# It has NOT been checked against the AMD KR260 carrier XDC / schematic
# (UG1092). Do not drive anything into gpio_out before verifying it, and put
# the corrected PACKAGE_PIN lines for gpio_out[*] / gpio_in[*] in this file.
# Track the hardware sign-off in docs/verification-checklist.md.
