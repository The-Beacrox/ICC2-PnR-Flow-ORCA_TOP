################################
#     Lab 3  - Powerplan       #
################################

# B1. Copy lib from floorplan step, then open block

set step "powerplan"
set previous_step "floorplan"

if {![file exist nlib]} {sh mkdir nlib} else {sh rm -rf nlib/* }
if {[file exist ../lab2_floorplan/nlib/$previous_step.nlib]} {
     sh cp -rf ../lab2_floorplan/nlib/$previous_step.nlib nlib/$step.nlib
} else {echo "Error: $previous_step  does not exist \nPlease check data $previous_step then retry" ; return }

####
open_lib nlib/$step.nlib
open_block ORCA_TOP
link


###
start_gui

# B2. Source power script to build power mesh
source -echo scripts/pns.tcl

set Top_PG_layer "M8"
create_terminal -of_objects [get_shapes -filter "shape_use==stripe && layer_name==$Top_PG_layer"]


# B3. Check PG connectivity
check_pg_connectivity

# B4. Check PG missing via
check_pg_missing_vias

# B5. Check PG drc
check_pg_drc


save_block
# B6.  Write floorplan for later re-use in ICC2
 write_floorplan -net_types {power ground} \
   -include_physical_status {fixed locked} \
   -read_def_options {-add_def_only_objects all -no_incremental} \
   -force -output ORCA_TOP.fp/

# B7. Write floorplan for DCG:
 write_floorplan -net_types {power ground} \
   -include_physical_status {fixed locked} \
   -format icc \
   -force -output ORCA_TOP.fp.dc

# B8. Save data and finish
save_block
save_lib -all
close_lib -all
