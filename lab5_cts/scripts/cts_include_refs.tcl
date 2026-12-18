##############################################################################
# cts_include_refs.tcl - cells allowed on the clock tree
#
# RECONSTRUCTED from the lab flow; not the original kit file.
# run.tcl already limits the CTS cells to LVT buffers/inverters, clock-gating
# cells, level shifters and flops. This file adds the drive strengths the tree
# may size to, and keeps the weakest ones out (slow edges on long clock nets).
##############################################################################

set CTS_BUF_REFS {NBUFFX4_LVT NBUFFX8_LVT NBUFFX16_LVT NBUFFX32_LVT}
set CTS_INV_REFS {INVX4_LVT INVX8_LVT INVX16_LVT INVX32_LVT}

foreach ref [concat $CTS_BUF_REFS $CTS_INV_REFS] {
    set cells [get_lib_cells -quiet */$ref]
    if {[sizeof_collection $cells] > 0} {
        set_attribute $cells dont_use false
        set_lib_cell_purpose -include cts $cells
    }
}

# Too weak for clock trunks.
foreach ref {NBUFFX2_LVT INVX0_LVT INVX1_LVT INVX2_LVT} {
    set cells [get_lib_cells -quiet */$ref]
    if {[sizeof_collection $cells] > 0} {
        set_lib_cell_purpose -exclude cts $cells
    }
}

# Equivalent-cell list written by derive_clock_cell_references in run.tcl.
if {[file exists cts_leq_set.tcl]} {
    source cts_leq_set.tcl
}
