##############################################################################
# redundant_via_rules.tcl - redundant (double-cut) via mapping
#
# RECONSTRUCTED from the lab flow; not the original kit file.
# Each single-cut via of SAED32nm 1P9M may be replaced by a 1x2 or 2x1 array of
# the same via after detail routing
# (route.common.post_detail_route_redundant_via_insertion is set in run.tcl).
# Check the via names with:  get_via_defs -tech [get_techs]
##############################################################################

remove_via_mappings -all

foreach via {VIA12SQ_C VIA23SQ_C VIA34SQ_C VIA45SQ_C VIA56SQ_C VIA67SQ_C VIA78SQ_C} {
    if {[sizeof_collection [get_via_defs -quiet -tech [get_techs] $via]] == 0} {
        echo "redundant_via_rules: via $via not found, skipped"
        continue
    }
    add_via_mapping -from [list $via 1x1] -to [list $via 1x2] -weight 10
    add_via_mapping -from [list $via 1x1] -to [list $via 2x1] -weight 10
}

report_via_mapping
