# validate_ip_licenses.tcl — check IP license status for the current project.
#
# report_ip_status -license_status returns a text table whose exact column
# layout varies between Vivado releases. Parse the table by header column name
# (Instance Name + License ... status) instead of matching substrings anywhere
# in the line. A whitelist of build-capable statuses is used so that unknown
# statuses are never silently accepted.

proc _vz_ip_status_fields {line} {
    set trimmed [string trim $line]
    if {[string first "|" $trimmed] >= 0} {
        set fields {}
        foreach part [split $trimmed "|"] {
            lappend fields [string trim $part]
        }
        # Drop the empty cells created by the outer border pipes.
        while {[llength $fields] > 0 && [lindex $fields 0] eq ""} {
            set fields [lrange $fields 1 end]
        }
        while {[llength $fields] > 0 && [lindex $fields end] eq ""} {
            set fields [lrange $fields 0 end-1]
        }
        return $fields
    }
    # Plain fixed-width tables separate columns with two or more spaces.
    regsub -all -- {[ \t]{2,}} $trimmed "\x01" split_line
    return [split $split_line "\x01"]
}

proc _vz_normalize_license_status {status} {
    set s [string trim $status]
    set s [string tolower $s]
    regsub -all -- {[ \t-]+} $s "_" s
    regsub -all -- {_+} $s "_" s
    return $s
}

proc validate_ip_licenses {project_name} {

    set valid_statuses {included hardware_evaluation purchased}
    set known_invalid_statuses {
        design_linking unlicensed not_licensed no_license
        expired denied unavailable license_not_found
    }

    set results ""
    set invalid_ip_lic 0
    set checked_ips 0
    set table_mode 0
    set inst_col -1
    set lic_col -1
    set ip_col -1

    if {[catch {report_ip_status -license_status -return_string} ip_status_str]} {
        puts stderr "ERROR: $project_name: report_ip_status failed: $ip_status_str"
        puts "License Validation = Error(s) detected"
        return 1
    }

    set ip_status_lines [split $ip_status_str "\n"]

    foreach line $ip_status_lines {
        set trimmed [string trim $line]
        if {$trimmed eq ""} {
            continue
        }
        # Table border lines (e.g. +----+----+) carry no data.
        if {[string index $trimmed 0] eq "+"} {
            continue
        }

        set fields [_vz_ip_status_fields $line]
        if {[llength $fields] == 0} {
            continue
        }
        set lower_fields {}
        foreach field $fields {
            lappend lower_fields [string tolower [string trim $field]]
        }

        # Detect the table header that names the instance and license columns.
        set header_inst_idx -1
        for {set c 0} {$c < [llength $lower_fields]} {incr c} {
            set h [lindex $lower_fields $c]
            if {$h eq "instance name" || [string match "*instance name*" $h]} {
                set header_inst_idx $c
                break
            }
        }
        if {$header_inst_idx >= 0} {
            set table_mode 1
            set inst_col $header_inst_idx
            set lic_col -1
            set ip_col -1
            for {set c 0} {$c < [llength $lower_fields]} {incr c} {
                set h [string trim [lindex $lower_fields $c]]
                if {$lic_col < 0 && [string match "*license*" $h]} {
                    set lic_col $c
                }
                if {$ip_col < 0 && ([string match "*ip*vlnv*" $h] || [string match "*ip name*" $h])} {
                    set ip_col $c
                }
            }
            # Prefer an explicit "License Status" (or "License") column.
            for {set c 0} {$c < [llength $lower_fields]} {incr c} {
                set h [string trim [lindex $lower_fields $c]]
                if {[string match "*license status*" $h] || $h eq "license"} {
                    set lic_col $c
                    break
                }
            }
            append results "$line\n"
            continue
        }

        if {!$table_mode} {
            continue
        }
        if {[llength $fields] <= $inst_col} {
            continue
        }
        set instance [string trim [lindex $fields $inst_col]]
        if {$instance eq "" || [string match "-*" $instance]} {
            continue
        }
        if {[string tolower $instance] eq "instance name"} {
            continue
        }

        if {$lic_col < 0 || [llength $fields] <= $lic_col} {
            incr invalid_ip_lic
            set msg "ERROR: $project_name: no license status column for IP instance '$instance' (row: $line)"
            puts stderr $msg
            append results "$msg\n"
            continue
        }

        set license [string trim [lindex $fields $lic_col]]
        set ip_name ""
        if {$ip_col >= 0 && [llength $fields] > $ip_col} {
            set ip_name [string trim [lindex $fields $ip_col]]
        }

        incr checked_ips
        set norm [_vz_normalize_license_status $license]
        if {[lsearch -exact $valid_statuses $norm] >= 0} {
            continue
        }

        incr invalid_ip_lic
        set reason "unknown/unsupported license status"
        if {$norm eq "design_linking"} {
            set reason "Design_Linking is not sufficient for bitstream generation"
        } elseif {[lsearch -exact $known_invalid_statuses $norm] >= 0} {
            set reason "license missing, expired or denied"
        }
        set row "instance '$instance'"
        if {$ip_name ne ""} {
            append row " IP '$ip_name'"
        }
        set msg "ERROR: $project_name: $row license status '$license' ($reason)"
        puts stderr $msg
        append results "$msg\n"
    }

    if {$checked_ips == 0} {
        if {[string trim $ip_status_str] eq ""} {
            puts "License Validation: project $project_name reported no IP rows"
        } else {
            puts stderr "ERROR: $project_name: could not parse any IP rows from report_ip_status output"
            puts "License Validation = Error(s) detected"
            if {$results ne ""} {
                puts "\n$results"
            }
            return 1
        }
    }

    if {$invalid_ip_lic == 0} {
        puts "License Validation: project $project_name ($checked_ips IP instance(s) checked)"
        puts "License Validation = Successful"
    } else {
        puts "License Validation: project $project_name ($invalid_ip_lic of $checked_ips IP instance(s) failed)"
        puts "License Validation = Error(s) detected"
        puts "\n$results"
    }

    return $invalid_ip_lic
}
