##############################################################################
# icc2_pnr_setup.tcl - common settings for the place & route labs
#
# RECONSTRUCTED: the lab sourced a copy of the Synopsys Reference Methodology
# setup file, which is not redistributed here. This short version keeps only
# what lab4-lab9 rely on.
##############################################################################

set DESIGN_NAME        ORCA_TOP
set DESIGN_LIBRARY     nlib/${step}.nlib
set REPORTS_DIR        reports

# Routing layers used by every lab (lab1 sets the directions).
set MIN_ROUTING_LAYER  M1
set MAX_ROUTING_LAYER  M8

# Tie-cell pattern (run.tcl sets the tie-cell purpose and fanout).
set TIE_LIB_CELL_PATTERN_LIST "*/TIE*"

# Fillers inserted in lab9.
set FILLER_CELLS       {*/SHFILL128_HVT */SHFILL64_HVT */SHFILL3_HVT */SHFILL2_HVT */SHFILL1_HVT}

# Messages and run-time.
set_message_info -id PVT-012 -limit 10
set_host_options -max_cores 8

file mkdir $REPORTS_DIR
