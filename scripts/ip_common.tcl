# ip_common.tcl — selective IP catalog support for project scripts.
#
# The ip/ directory is a reusable catalog. A project opts in to individual IP
# through projects/<project>/ip.list (one directory name per line, comments
# start with #). Only the listed IP are made available to the Vivado project;
# nothing under ip/ is added wholesale.

# Read a project's ip.list and return the IP directory names.
proc vz_read_ip_list {ip_list_path} {
    set names {}
    if {![file exists $ip_list_path]} {
        return $names
    }
    set fh [open $ip_list_path r]
    while {[gets $fh line] >= 0} {
        set line [string trim $line]
        if {$line eq "" || [string index $line 0] eq "#"} {
            continue
        }
        lappend names $line
    }
    close $fh
    return $names
}

# Recursively collect HDL source files below a plain-RTL IP directory.
proc vz_hdl_files_under {dir} {
    set out {}
    foreach item [glob -nocomplain -directory $dir *] {
        if {[file isdirectory $item]} {
            set out [concat $out [vz_hdl_files_under $item]]
        } elseif {[regexp -nocase {\.(v|sv)$} $item]} {
            lappend out $item
        }
    }
    return $out
}

# Apply a project's ip.list to the currently open Vivado project.
#
# Packaged IP (containing component.xml) is added as an IP repository path.
# Plain-RTL IP (no component.xml) has its HDL sources added to sources_1.
# IP-XACT interface-only directories (e.g. ip/interfaces) are added to the IP
# repository path too so their interface definitions are discoverable.
proc vz_apply_project_ips {repo_root ip_list_path} {
    set names [vz_read_ip_list $ip_list_path]
    if {[llength $names] == 0} {
        puts "INFO: project IP list is empty ($ip_list_path); no catalog IP added"
        return $names
    }

    puts "INFO: project IP list ($ip_list_path): [join $names {, }]"
    set repos {}
    set rtl_files {}
    foreach name $names {
        set ip_dir [file join $repo_root ip $name]
        if {![file isdirectory $ip_dir]} {
            error "project ip.list references unknown IP '$name' (expected $ip_dir)"
        }
        if {[file exists [file join $ip_dir component.xml]]} {
            lappend repos $ip_dir
        } else {
            set files [vz_hdl_files_under $ip_dir]
            if {[llength $files] > 0} {
                puts "INFO: IP '$name' is plain RTL; adding [llength $files] source file(s)"
                set rtl_files [concat $rtl_files $files]
            } elseif {[llength [glob -nocomplain -directory $ip_dir -tails *.xml]] > 0} {
                puts "INFO: IP '$name' provides IP-XACT interface definitions; adding to IP repository path"
                lappend repos $ip_dir
            } else {
                error "IP '$name' has no component.xml, HDL sources, or interface XML"
            }
        }
    }

    if {[llength $repos] > 0} {
        set existing {}
        if {![catch {get_property ip_repo_paths [current_fileset]} cur_repos]} {
            set existing $cur_repos
        }
        set merged {}
        foreach path [concat $existing $repos] {
            if {$path ne "" && [lsearch -exact $merged $path] < 0} {
                lappend merged $path
            }
        }
        set_property ip_repo_paths $merged [current_fileset]
        update_ip_catalog
    }
    if {[llength $rtl_files] > 0} {
        add_files -norecurse $rtl_files
        update_compile_order -fileset sources_1
    }
    return $names
}
