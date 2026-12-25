set release_state public

if {[string match -nocase "yes" $clean]} {
   # Clean up project output products.

   # Open the existing project.
   puts ""
   puts "***** Opening Vivado project ${projects_folder}/${board}_${project}.xpr ..."
   open_project ${projects_folder}/${board}_${project}.xpr
   
   # Reset output products.
   reset_target all [get_files ${projects_folder}/${board}_${project}.srcs/sources_1/bd/${board}_${project}/${board}_${project}.bd]

   # Reset design runs.
   reset_run impl_1
   reset_run synth_1

   # Reset project.
   reset_project
} else {
   # Create Vivado project
   puts ""
   puts "***** Creating Vivado project..."
   source ${boards_folder}/$board/$project/${board}_${project}.tcl -notrace
   custom_create_project ${board}_${project} $projects_folder $scriptdir
   
   # Set synthesis language for project
   # SystemVerilog/Verilog is used by all HDL sources
   set synth_lang Verilog
   puts ""
   puts "***** Setting synthesis language for project to ${synth_lang}..."
   set_property target_language ${synth_lang} [current_project]

   # Import the constraints that are needed
   puts ""
   puts "***** Importing constraints file(s)..."
   custom_import_constraints ${boards_folder} ${board} ${project}

   # Apply board specific project property settings
   puts ""
   puts "***** Assigning Vivado project board_part property to ultra96v2..."
   set_property board_part custom-tria:Ultra96v2:part0:1.3 [current_project]

   # Add only the custom IP listed in this project's ip.list.
   puts ""
   puts "***** Adding project IP from ip.list..."
   vz_apply_project_ips $repo_root [file join [file dirname [file normalize [info script]]] ip.list]
   
   # Create block design
   puts ""
   puts "***** Creating block design..."
   create_bd_design ${board}_${project}
   set design_name ${board}_${project}
   
   # Add processing system presets from board definitions.
   puts ""
   puts "***** Adding processing system presets from board definition..."
   custom_add_ps_preset ${board}_${project} $projects_folder $scriptdir

   # Add User IO presets from board definitions.
   puts ""
   puts "***** Adding defined IP blocks to block design..."
   custom_add_user_io_preset ${board}_${project} $projects_folder $scriptdir

   # Assign peripheral addresses
   puts ""
   puts "***** Assigning peripheral addresses..."
   custom_assign_addresses ${board}_${project} $projects_folder $scriptdir

   # Redraw the BD and validate the design
   puts ""
   puts "***** Validating the block design..."
   regenerate_bd_layout
   save_bd_design
   set err_before [vz_error_count]
   if {[catch {validate_bd_design} err]} {
      error "validate_bd_design failed: $err"
   }
   vz_assert_no_new_errors $err_before "validate_bd_design"

   # Make sure user has required IP licenses before building the design
   puts ""
   puts "***** Validating IP licenses..."
   source $scripts_folder/validate_ip_licenses.tcl
   set ret [validate_ip_licenses ${board}_${project}]
   if {$ret != 0} {
      error "!! Detected missing license !!"
   }

   # Create HDL wrapper for design and add to project
   puts ""
   puts "***** Creating top level HDL wrapper for design and adding to project..."
   set err_before [vz_error_count]
   if {[catch {make_wrapper -files [get_files ${projects_folder}/${board}_${project}.srcs/sources_1/bd/${board}_${project}/${board}_${project}.bd] -top} wrapper]} {
      error "make_wrapper failed for ${board}_${project}: $wrapper"
   }
   vz_assert_no_new_errors $err_before "make_wrapper"
   # Add the generated Verilog wrapper for the SystemVerilog project
   set wrapper_file ${projects_folder}/${board}_${project}.srcs/sources_1/bd/${board}_${project}/hdl/${board}_${project}_wrapper.v
   if {![file exists $wrapper_file]} {
      error "make_wrapper did not generate $wrapper_file"
   }
   add_files -norecurse $wrapper_file
   
   # Add Vitis directives
   puts ""
   puts "***** Adding Vitis directves to design..."
   custom_add_vitis_directives ${board}_${project} $projects_folder $scriptdir
   #~ update_compile_order -fileset sources_1
   #~ import_files
   
   # Build the binary
   #*-*-*-*-*-*-*-*-*-*-*-*-*-*-*-*-*-*-*-*-*-*-*-*-*-*-*-*-*-*-*-*-*-*-*-*-*-*-*
   #*- KEEP OUT, do not touch this section unless you know what you are doing! -*
   #*-*-*-*-*-*-*-*-*-*-*-*-*-*-*-*-*-*-*-*-*-*-*-*-*-*-*-*-*-*-*-*-*-*-*-*-*-*-*
   puts ""
   puts "***** Building binary..."
   # change to scripts folder to allow for easier use of command history 
   puts ""
   puts "***** Changing directories to ${scripts_folder}"
   cd $scripts_folder
   update_compile_order -fileset sources_1
   update_compile_order -fileset sim_1
   save_bd_design
   puts ""
   puts "***** Launch Vivado synthesis using ${numberOfCores} CPUs"
   set err_before [vz_error_count]
   launch_runs synth_1 -jobs $numberOfCores
   puts ""
   puts "***** Wait for synthesis to complete..."
   wait_on_run synth_1
   if {[get_property PROGRESS [get_runs synth_1]] != "100%"} {
      puts ""
      error "##### ERROR: Synthesis synth_1 failed!"
   }
   set run_status [get_property STATUS [get_runs synth_1]]
   if {![string match "*synth_design Complete*" $run_status]} {
      error "##### ERROR: Synthesis synth_1 stopped at '$run_status'!"
   }
   vz_assert_no_new_errors $err_before "synth_1"
   puts ""
   puts "***** This Vivado implementation will use ${numberOfCores} CPUs"
   set err_before [vz_error_count]
   launch_runs impl_1 -to_step write_bitstream -jobs $numberOfCores
   puts ""
   puts "***** Wait for bitstream to be written..."
   wait_on_run impl_1
   if {[get_property PROGRESS [get_runs impl_1]] != "100%"} {
      puts ""
      error "##### ERROR: Implementation impl_1 failed!"
   }
   set run_status [get_property STATUS [get_runs impl_1]]
   if {![string match "*write_bitstream Complete*" $run_status]} {
      error "##### ERROR: Implementation impl_1 stopped at '$run_status'!"
   }
   vz_assert_no_new_errors $err_before "impl_1"
   #*-*-*-*-*-*-*-*-*-*-*-*-*-*-*-*-*-*-*-*-*-*-*-*-*-*-*-*-*-*-*-*-*-*-*-*-*-*-*
   #*- KEEP OUT, do not touch this section unless you know what you are doing! -*
   #*-*-*-*-*-*-*-*-*-*-*-*-*-*-*-*-*-*-*-*-*-*-*-*-*-*-*-*-*-*-*-*-*-*-*-*-*-*-*
   puts ""
   puts "***** Open the implemented design..."
   open_run impl_1
   puts ""
   puts "***** Write and validate the design archive..."
   if {[get_property platform.extensible [current_project]] == "true"} {
      set err_before [vz_error_count]
      if {[catch {write_hw_platform -file ${projects_folder}/${board}_${project}.xsa -include_bit -force} err]} {
         error "write_hw_platform failed: $err"
      }
      vz_assert_no_new_errors $err_before "write_hw_platform"
      if {![file exists ${projects_folder}/${board}_${project}.xsa]} {
         error "write_hw_platform did not produce ${projects_folder}/${board}_${project}.xsa"
      }
   } else {
      set err_before [vz_error_count]
      if {[catch {write_hw_platform -fixed -file ${projects_folder}/${board}_${project}.xsa -include_bit -force} err]} {
         error "write_hw_platform failed: $err"
      }
      vz_assert_no_new_errors $err_before "write_hw_platform"
      if {![file exists ${projects_folder}/${board}_${project}.xsa]} {
         error "write_hw_platform did not produce ${projects_folder}/${board}_${project}.xsa"
      }
   }
   set err_before [vz_error_count]
   if {[catch {validate_hw_platform ${projects_folder}/${board}_${project}.xsa -verbose} valid]} {
      error "validate_hw_platform failed: $valid"
   }
   vz_assert_no_new_errors $err_before "validate_hw_platform"
   if {[string is boolean -strict $valid] && !$valid} {
      error "validate_hw_platform rejected ${projects_folder}/${board}_${project}.xsa"
   }
   puts ""
   puts "***** Close the implemented design..."
   close_design
}
