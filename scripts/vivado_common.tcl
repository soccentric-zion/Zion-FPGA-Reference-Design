# vivado_common.tcl — helpers shared by the Zion Vivado scripts.
#
# Sourced by scripts/create_project.tcl and scripts/build.tcl (and used by
# projects/zion/bd/zion_bd.tcl through them). Deliberately free of IP or board knowledge so it
# is also usable from a plain `vivado -mode batch` session.

# Print an error and stop the batch run with a non-zero exit status.
proc vz_die {msg} {
    puts stderr "ERROR: $msg"
    exit 1
}

# Fail unless the running Vivado is exactly $required (e.g. "2025.2").
# The version is pinned because the XSA has to line up with meta-zion's
# AMD rel-v2025.2 layers and with Vivado's board/IP revisions.
# Opt-out for testing only: set VIVADO_VERSION_OVERRIDE=1 in the environment
# to accept any version (loudly warned about; artifacts must not ship).
proc vz_require_version {required} {
    if {[catch {version -short} have]} {
        vz_die "cannot query the Vivado version (not running under Vivado?): $have"
    }
    if {$have ne $required} {
        # The global namespace is spelled out: inside a proc Vivado's env array
        # is not reachable as a bare `env(...)` element read .
        if {[info exists ::env(VIVADO_VERSION_OVERRIDE)] && $::env(VIVADO_VERSION_OVERRIDE) eq "1"} {
            puts "WARNING: VIVADO_VERSION_OVERRIDE=1 — proceeding with Vivado $have (expected $required)."
            puts "WARNING: the XSA will NOT match meta-zion's rel-v2025.2 layers; testing artifacts only."
            return $have
        }
        vz_die "Vivado $required required, found $have"
    }
    return $have
}

# Number of ERROR messages emitted so far in this session, or -1 when the
# counter is unavailable. Used to turn "Vivado printed an error but carried on"
# into a hard failure for commands that only warn on failure.
proc vz_error_count {} {
    if {[catch {get_msg_config -count -severity {ERROR}} n]} {
        return -1
    }
    if {![string is integer -strict $n]} {
        return -1
    }
    return $n
}

# Abort when new ERROR messages appeared since $before (a vz_error_count value).
# Returns the current count so callers can chain checks.
proc vz_assert_no_new_errors {before context} {
    if {$before < 0} {
        puts "WARNING: $context: Vivado error counter unavailable (get_msg_config unsupported); cannot gate on new ERROR messages"
        return -1
    }
    set after [vz_error_count]
    if {$after < 0} {
        puts "WARNING: $context: Vivado error counter became unavailable; cannot gate on new ERROR messages"
        return -1
    }
    if {$after > $before} {
        vz_die "$context produced [expr {$after - $before}] Vivado ERROR message(s); see the log above"
    }
    return $after
}
