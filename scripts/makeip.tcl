# makeip.tcl — repackage one IP from the ip/ catalog directory.
#
# Compatibility helper for projects migrated from the hdl tree. The IP's own
# packaging Tcl (ip/<ip_name>/<ip_name>.tcl or a project-provided helper) is
# sourced from the catalog directory, so ip/ remains independent of projects.
#
# Usage (from the repository root):
#   vivado -mode batch -source scripts/makeip.tcl -tclargs <ip_name> [--temp]
#   --temp makes a scratch copy under build/ip_package/<ip_name>/ so the
#   source catalog is not dirtied by Vivado project/component outputs.

proc custom_generate_ip {ip_name {use_temp 0}} {
    puts "Making $ip_name..."
    set script_dir [file dirname [file normalize [info script]]]
    set repo_root  [file dirname $script_dir]
    set ip_dir     [file join $repo_root ip $ip_name]

    if {![file isdirectory $ip_dir]} {
        error "IP '$ip_name' not found in [file join $repo_root ip]"
    }

    if {$use_temp} {
        set work_root [file join $repo_root build ip_package]
        set run_dir   [file join $work_root $ip_name]
        file mkdir $work_root
        if {[file exists $run_dir]} {
            file delete -force $run_dir
        }
        file copy -force $ip_dir $run_dir
        puts "INFO: packaging in scratch copy $run_dir"
    } else {
        set run_dir $ip_dir
    }

    set ip_tcl [file join $run_dir ${ip_name}.tcl]
    if {![file exists $ip_tcl]} {
        error "packaging Tcl not found for IP '$ip_name': $ip_tcl"
    }

    source $ip_tcl -notrace
    set old_dir [pwd]
    if {[catch {
        cd $run_dir
        make_ip $ip_name
    } err]} {
        cd $old_dir
        error "packaging $ip_name failed: $err"
    }
    cd $old_dir
    puts "INFO: packaged $ip_name in $run_dir"
}

if {[info exists argv] && [llength $argv] >= 1} {
    set ip_name [lindex $argv 0]
    set use_temp 0
    foreach arg [lrange $argv 1 end] {
        switch -- $arg {
            --temp { set use_temp 1 }
            default {
                puts stderr "ERROR: unknown option '$arg' (usage: <ip_name> \[--temp\])"
                exit 1
            }
        }
    }
    if {[catch {custom_generate_ip $ip_name $use_temp} err]} {
        puts stderr "ERROR: $err"
        exit 1
    }
} elseif {[info exists argv] && [llength $argv] > 0} {
    puts stderr "ERROR: usage: <ip_name> \[--temp\]"
    exit 1
}
