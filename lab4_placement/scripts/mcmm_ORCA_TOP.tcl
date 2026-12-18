##############################################################################
# mcmm_ORCA_TOP.tcl - modes, corners and scenarios for ORCA_TOP
#
# RECONSTRUCTED: rewritten from the lab notes, not the original kit file.
# Scenario names and constraints match the ones used in lab4-lab8 and in
# docs/timing_closure_report.md:
#   setup : ss_Cmax_125c_func, ss_Cmax_m40c_func, ss_Cmax_125c_test
#   hold  : ff_Cmin_125c_func
#   uncertainty 0.10 ns setup / 0.05 ns hold, OCV derate early 0.95 / late 1.05
# File names under REF_DIR are the usual SAED32 / ORCA_TOP kit names; adjust
# them to your copy of the kit, then check the result with report_pvt.
##############################################################################

set REF_DIR     ../ref
set DESIGN_DIR  ../lab1_import_design/Data_In/ORCA_TOP_design_data

set TLUP_CMAX   $REF_DIR/tech/saed32nm_1p9m_Cmax.lv.nxtgrd
set TLUP_CMIN   $REF_DIR/tech/saed32nm_1p9m_Cmin.lv.nxtgrd

set SDC_FUNC    $DESIGN_DIR/ORCA_TOP.func.sdc
set SDC_TEST    $DESIGN_DIR/ORCA_TOP.test.sdc

# Supply voltages per corner (V).  {net slow fast}
array set SUPPLY_V {
    VDD   {0.75 0.95}
    VDDH  {0.95 1.16}
    VSS   {0.00 0.00}
}

remove_scenarios -all
remove_corners   -all
remove_modes     -all

# --- parasitic models --------------------------------------------------------
read_parasitic_tech -tlup $TLUP_CMAX -name Cmax
read_parasitic_tech -tlup $TLUP_CMIN -name Cmin

# --- modes -------------------------------------------------------------------
create_mode func
create_mode test

# --- corners -------------------------------------------------------------------
# The lab report lists 4 corners; only the 3 corners used by the 4 scenarios
# are known, so only those are created here.
# name           process  temp  parasitic  voltage index (0 = slow, 1 = fast)
foreach {corner process temp rc vi} {
    ss_Cmax_125c  slow    125   Cmax 0
    ss_Cmax_m40c  slow    -40   Cmax 0
    ff_Cmin_125c  fast    125   Cmin 1
} {
    create_corner $corner
    current_corner $corner
    set_parasitic_parameters -early_spec $rc -late_spec $rc -corners $corner
    set_process_label $process -corners $corner
    set_temperature $temp -corners $corner
    foreach net {VDD VDDH VSS} {
        set_voltage [lindex $SUPPLY_V($net) $vi] -object_list [get_supply_nets $net] -corners $corner
    }
}

# --- scenarios -----------------------------------------------------------------
create_scenario -name ss_Cmax_125c_func -mode func -corner ss_Cmax_125c
create_scenario -name ss_Cmax_m40c_func -mode func -corner ss_Cmax_m40c
create_scenario -name ff_Cmin_125c_func -mode func -corner ff_Cmin_125c
create_scenario -name ss_Cmax_125c_test -mode test -corner ss_Cmax_125c

# Constraints per mode (clocks, I/O delays, exceptions come from the SDC).
foreach scen {ss_Cmax_125c_func ss_Cmax_m40c_func ff_Cmin_125c_func} {
    current_scenario $scen
    source -echo $SDC_FUNC
}
current_scenario ss_Cmax_125c_test
source -echo $SDC_TEST

# Uncertainty and derates on every scenario.
foreach_in_collection scen [all_scenarios] {
    current_scenario $scen
    set_clock_uncertainty 0.10 -setup [all_clocks]
    set_clock_uncertainty 0.05 -hold  [all_clocks]
    set_timing_derate -early 0.95 -cell_delay -net_delay
    set_timing_derate -late  1.05 -cell_delay -net_delay
}

# --- what each scenario is used for ---------------------------------------------
set_scenario_status ss_Cmax_125c_func -active true -setup true  -hold false -leakage_power false -dynamic_power true  -max_transition true -max_capacitance true
set_scenario_status ss_Cmax_m40c_func -active true -setup true  -hold false -leakage_power false -dynamic_power false -max_transition true -max_capacitance true
set_scenario_status ss_Cmax_125c_test -active true -setup true  -hold false -leakage_power false -dynamic_power false -max_transition true -max_capacitance true
set_scenario_status ff_Cmin_125c_func -active true -setup false -hold true  -leakage_power true  -dynamic_power false -max_transition true -max_capacitance true

current_scenario ss_Cmax_125c_func
report_scenarios
