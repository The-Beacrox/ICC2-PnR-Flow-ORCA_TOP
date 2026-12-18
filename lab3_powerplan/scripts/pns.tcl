##############################################################################
# pns.tcl - power network for ORCA_TOP (SAED32nm 1P9M)
#
# RECONSTRUCTED: the original pns.tcl of the lab kit was not kept. This version
# was rewritten from the lab flow (top PG layer M8, two voltage areas:
# DEFAULT_VA and PD_RISC_CORE) and has not been re-run on ICC2.
# Check the supply net names against ORCA_TOP.upf before use
# (report_power_domains / get_supply_nets).
##############################################################################

# --- supply nets -------------------------------------------------------------
set PG_GND        VSS
set PG_PWR_TOP    VDD     ;# supply of DEFAULT_VA
set PG_PWR_CORE   VDDH    ;# supply of PD_RISC_CORE (check the UPF)

# --- mesh geometry (um) ------------------------------------------------------
set MESH_H_LAYER  M7
set MESH_V_LAYER  M8
set MESH_WIDTH    2.0
set MESH_PITCH    40.0
set MESH_SPACING  1.0

# Clean up any earlier attempt so the script can be re-sourced.
remove_pg_strategies -all
remove_pg_patterns   -all
remove_pg_regions    -all
remove_pg_via_master_rules -all
remove_routes -net_types {power ground} -ring -stripe -macro_pin_connect -lib_cell_pin_connect > /dev/null

connect_pg_net -automatic

# --- 1. upper mesh -----------------------------------------------------------
create_pg_mesh_pattern P_top_mesh \
    -layers [list \
        [list [list horizontal_layer: $MESH_H_LAYER] [list width: $MESH_WIDTH] \
              [list spacing: interleaving] [list pitch: $MESH_PITCH] [list offset: 10]] \
        [list [list vertical_layer: $MESH_V_LAYER] [list width: $MESH_WIDTH] \
              [list spacing: interleaving] [list pitch: $MESH_PITCH] [list offset: 10]]] \
    -via_rule {{intersection: adjacent} {via_master: default}}

# VDD/VSS mesh over the whole core, kept out of PD_RISC_CORE.
set_pg_strategy S_top_mesh \
    -core \
    -pattern [list {name: P_top_mesh} [list nets: [list $PG_PWR_TOP $PG_GND]] {offset_start: {10 10}}] \
    -extension {{stop: outermost_ring}} \
    -blockage [list [list voltage_areas: PD_RISC_CORE]]

# VDDH/VSS mesh inside PD_RISC_CORE only.
set_pg_strategy S_core_mesh \
    -voltage_areas PD_RISC_CORE \
    -pattern [list {name: P_top_mesh} [list nets: [list $PG_PWR_CORE $PG_GND]] {offset_start: {10 10}}] \
    -extension {{stop: innermost_ring}}

# --- 2. macro pin connection (SRAM PG pins) ---------------------------------
create_pg_macro_conn_pattern P_macro_pins -pin_conn_type scattered_pin -layers {M5 M6}
set_pg_strategy S_macro_pins \
    -macros [get_cells -physical_context -filter "design_type==macro"] \
    -pattern {{name: P_macro_pins} {nets: {VDD VDDH VSS}}}

# --- 3. standard-cell rails on M1 -------------------------------------------
create_pg_std_cell_conn_pattern P_std_rail -layers {M1} -rail_width {0.094 0.094}
set_pg_strategy S_std_rail_top \
    -core \
    -pattern [list {name: P_std_rail} [list nets: [list $PG_PWR_TOP $PG_GND]]] \
    -blockage [list [list voltage_areas: PD_RISC_CORE]]
set_pg_strategy S_std_rail_core \
    -voltage_areas PD_RISC_CORE \
    -pattern [list {name: P_std_rail} [list nets: [list $PG_PWR_CORE $PG_GND]]]

# --- 4. build ----------------------------------------------------------------
compile_pg -strategies {S_top_mesh S_core_mesh}
compile_pg -strategies {S_macro_pins}
compile_pg -strategies {S_std_rail_top S_std_rail_core}

# Quick sanity check (run.tcl runs the full checks afterwards).
check_pg_connectivity -check_std_cell_pins none
