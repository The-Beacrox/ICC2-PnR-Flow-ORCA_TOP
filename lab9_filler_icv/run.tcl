##########################################
##     Lab 9  - Filler,ICV               #
##########################################
set step "filler_icv"
set previous_step "routeOpt"

if {![file exist nlib]} {sh mkdir nlib} else {sh rm -rf nlib/* }
if {[file exist ../lab8_routeOpt/nlib/$previous_step.nlib]} {
   sh cp -rf ../lab8_routeOpt/nlib/$previous_step.nlib nlib/$step.nlib
   } else {echo "Error: $previous_step  does not exist \nPlease check data $previous_step then retry" ;return }
   sh mkdir -p reports/

   ####
   open_lib nlib/$step.nlib
   open_block ORCA_TOP
   link

####################
# Remove filler
if {[sizeof_collection [get_cells -physical_context xofiller* -q]]>0} {
   remove_cell [get_cells -physical_context xofiller*]
}

####################
# Filler cell insertion
set SH_FILLERS "*/SHFILL128_HVT */SHFILL64_HVT */SHFILL3_HVT */SHFILL2_HVT */SHFILL1_HVT */SHFILL2_RVT */SHFILL1_RVT"
create_stdcell_fillers -lib_cells $SH_FILLERS
connect_pg_net

####################
# ICV In-Design DRC
set_app_options -name signoff.check_drc.runset              -value ../ref/icv_runsets/saed32nm_1p9m_drc_rules.rs
set_app_options -name signoff.check_drc.max_errors_per_rule -value 1000
set_app_options -name signoff.check_drc.run_dir             -value "z_icvDRC_run"

# To reduce runtime, we only check a few layers
signoff_check_drc -select_rules { "M2*" "M3*" "M4*" "M5*" "M6*" }
save_lib

## set_app_options -name signoff.fix_drc.init_drc_error_db -value "z_icvDRC_run"
## signoff_fix_drc -select_rules { "M2*" "M3*" "M4*" "M5*" "M6*" }


####################
# ICV In-Design Metal Fill

set_app_options -name signoff.create_metal_fill.runset -value ../ref/icv_runsets/saed32nm_1p9m_mfill_rules.rs

signoff_create_metal_fill

# Or to perform track fill:
# signoff_create_metal_fill -track_fill generic

save_block
save_lib -all
close_lib -all
