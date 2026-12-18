###########################################
###     Lab 5  - Clock tree Synthesis      #
############################################
set step "cts"
set previous_step "placement"

if {![file exist nlib]} {sh mkdir nlib} else {sh rm -rf nlib/* }
if {[file exist ../lab4_placement/nlib/$previous_step.nlib]} {
   sh cp -rf ../lab4_placement/nlib/$previous_step.nlib nlib/$step.nlib
} else {echo "Error: $previous_step  does not exist \nPlease check data $previous_step then retry" ;return }

open_lib nlib/$step.nlib
open_block ORCA_TOP
link
###
# B2. Check clock name of all modes by command:
mark_clock_trees -clear
set_attribute [get_nets -physical_context -f "dont_touch==true"] dont_touch false

synthesize_clock_trees -propagate_only
current_mode func
get_clocks   ;# How many clock in func mode?
#######
set dt [get_nets -hierarchical -quiet -filter "dont_touch==true"]
echo "Net dont_touch truoc khi go: [sizeof_collection $dt]"
foreach_in_collection n $dt {echo "   [get_object_name $n]"}
if {[sizeof_collection $dt] > 0} {set_dont_touch $dt false}
echo "Net dont_touch sau khi go: [sizeof_collection [get_nets -hierarchical -quiet -filter dont_touch==true]]"
############
foreach_in_collection c [get_cells I_SDRAM_TOP/I_SDRAM_IF/sd_mux_dq_out_* -filter "ref_name==MUX21X1_RVT"] {
  set_dont_touch $c false
    size_cell $c [get_lib_cells saed32_lvt/MUX21X2_LVT]
}
###########
#########
## B3. Check clock summary, clock structure
sh mkdir -p reports
report_clock_qor -type summary  > reports/${step}.func.prects.clock.summary
report_clock_qor -type structure > reports/${step}.func.prects.clock.structure


#### set clock balance point
foreach_in_collection scen [get_scenarios -filter "active==true"] {
current_scenario $scen
## B4. Check Clock Tree Balance Points
## Pin1: I_SDRAM_TOP/I_SDRAM_IF/sd_mux_CK/S0
set_clock_balance_points  -consider_for_balancing true  -balance_points [get_pins "I_SDRAM_TOP/I_SDRAM_IF/sd_mux_*/S0"]

## Pin 2: I_SDRAM_TOP/I_SDRAM_IF/sd_mux_CKn/S0
set_clock_balance_points  -consider_for_balancing false  -balance_points [get_pins "I_SDRAM_TOP/I_SDRAM_IF/sd_mux_CKn/S0"]
}
current_scenario ss_Cmax_m40c_func


report_clock_balance_points > report_clock_balance_points.rpt
# Check pin 1 and pin 2 in this file report_clock_balance_points.rpt
report_clock_qor -type structure > func.prects.clock.structure_2nd
# check pin 1 and pin 2 in file func.prects.clock.structure_2nd, and compare with file func.prects.clock.structure
## B5. set Dont Touch Cells
set_dont_touch [get_cells "I_SDRAM_TOP/I_SDRAM_IF/sd_mux_*"]
report_dont_touch I_SDRAM_TOP/I_SDRAM_IF/sd_mux_*

set_dont_touch [get_cells "I_CLOCKING/sys_clk_in_reg"]
report_dont_touch I_CLOCKING/sys_clk_in_reg

## B6. Set Clock Tree Targets
set_clock_tree_options -target_skew 0.05 -corners [get_corners ss*]
set_clock_tree_options -target_skew 0.02 -corners [get_corners ff*]

report_clock_tree_options


## B7. Set cell type for CTS

derive_clock_cell_references -output cts_leq_set.tcl > /dev/null

set CTS_CELLS [get_lib_cells "*/NBUFF*LVT  */INVX*_LVT  */CGL* */LSUP* */*DFF*"]
set_attribute $CTS_CELLS dont_use false

set_lib_cell_purpose -exclude cts [get_lib_cells ]
set_lib_cell_purpose -include cts $CTS_CELLS
source scripts/cts_include_refs.tcl

#source scripts/cts_include_refs.tcl
report_lib_cells -objects [get_lib_cells] -columns {name:20 valid_purposes dont_touch}

## CTS NDRs
####################################

source -echo scripts/ndr.tcl

report_routing_rules -verbose

report_clock_routing_rules


## Timing and DRC Setup
####################################

#      Ensure that driving cells are specified on all clock ports
report_ports -verbose [get_ports *clk]
set_driving_cell -scenarios [all_scenarios] -lib_cell NBUFFX4_RVT [get_ports ate_clk]

report_ports -verbose [get_ports *clk]

report_clocks -skew

#      Change the uncertainty for all clocks in all scenario
foreach_in_collection scen [all_scenarios] {
  current_scenario $scen
  set_clock_uncertainty 0.1 -setup [all_clocks]
  set_clock_uncertainty 0.05 -hold [all_clocks]
}

#      Set a max transition for the clocks in func mode only
current_mode func
set_max_transition 0.15 -clock_path [get_clocks] -corners [all_corners]

set_app_options -name time.remove_clock_reconvergence_pessimism -value true

report_clock_settings

## Disable CCD feature
set_app_options -name clock_opt.flow.enable_ccd -value false
#####
check_clock_trees > reports/check_clock_trees_before_cts.rpt
redirect -variable ck {check_clock_trees}
echo "So canh bao CTS-012 truoc CTS: [regexp -all {CTS-012} $ck]"
# [SUA] da bo dong "return" o day de script chay tiep xuong clock_opt
########
clock_opt -to route_clock

# [SUA] Fix clock gating path SDRAM: upsize U90 va HFS buffer sau CTS
size_cell I_SDRAM_TOP/I_SDRAM_IF/U90 [get_lib_cells saed32_lvt/OA21X2_LVT]
size_cell I_SDRAM_TOP/HFSBUF_509_2412 [get_lib_cells saed32_lvt/NBUFFX8_LVT]
legalize_placement -incremental
echo "U90    = [get_attribute [get_cells I_SDRAM_TOP/I_SDRAM_IF/U90] ref_name]"
echo "HFSBUF = [get_attribute [get_cells I_SDRAM_TOP/HFSBUF_509_2412] ref_name]"

save_block
check_clock_trees > reports/check_clock_trees_after_cts.rpt
report_qor -summary > reports/cts.qor_summary.rpt
# [SUA] them report path setup te nhat
report_timing -scenarios ss_Cmax_m40c_func -max_paths 5 -nosplit -input_pins -nets -transition_time -capacitance > reports/worst_setup.rpt
report_timing -from I_CLOCKING/sdram_rst_n_buf_reg/CLK -path_type full_clock_expanded -nosplit > reports/rst_flop_latency.rpt
report_clock_qor -to I_SDRAM_TOP/I_SDRAM_IF/sd_mux_*/S0 -corners ss_Cmax_125c > Latency_of_exception_pins.rpt

###
# Report full clock reports
report_clock_qor -type structure > funx.cts.clock.structure.rpt
report_clock_qor -type latency > funx.cts.clock.latency.rpt
report_clock_qor -type summary > funx.cts.clock.summary.rpt


save_lib -all
exit

# Also, have a look at the clock latency graph
