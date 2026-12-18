##############################################################################
# ndr.tcl - non-default routing rules for the clock tree
#
# RECONSTRUCTED from the lab flow; not the original kit file.
# Clock trunk nets: double width, double spacing, M4-M7, shielded by spacing.
# Clock leaf nets (to the flops): default width, double spacing, M2-M5.
##############################################################################

if {[get_routing_rules -quiet CTS_2W2S] != ""} {remove_routing_rules CTS_2W2S}
if {[get_routing_rules -quiet CTS_1W2S] != ""} {remove_routing_rules CTS_1W2S}

create_routing_rule CTS_2W2S \
    -default_reference_rule \
    -multiplier_width 2 \
    -multiplier_spacing 2

create_routing_rule CTS_1W2S \
    -default_reference_rule \
    -multiplier_spacing 2

# Root and internal (trunk) nets.
set_clock_routing_rules -net_type root     -rules CTS_2W2S -min_routing_layer M4 -max_routing_layer M7
set_clock_routing_rules -net_type internal -rules CTS_2W2S -min_routing_layer M4 -max_routing_layer M7

# Sink (leaf) nets.
set_clock_routing_rules -net_type sink     -rules CTS_1W2S -min_routing_layer M2 -max_routing_layer M5
