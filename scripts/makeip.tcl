# makeip.tcl — repackage one IP from the ip/ catalog directory.
#
# Compatibility helper for projects migrated from the hdl tree. The IP's own
# packaging Tcl (ip/<ip_name>/<ip_name>.tcl or a project-provided helper) is
# sourced from the catalog directory, so ip/ remains independent of projects.

proc custom_generate_ip {ip_name} {
    puts "Making $ip_name..."
    set script_dir [file dirname [file normalize [info script]]]
    set repo_root  [file dirname $script_dir]
    set ip_dir     [file join $repo_root ip $ip_name]
    set ip_tcl     [file join $ip_dir ${ip_name}.tcl]

    if {![file isdirectory $ip_dir]} {
        error "IP '$ip_name' not found in [file join $repo_root ip]"
    }
    if {![file exists $ip_tcl]} {
        error "packaging Tcl not found for IP '$ip_name': $ip_tcl"
    }

    source $ip_tcl -notrace
    cd $ip_dir
    make_ip $ip_name
    cd $script_dir
}
