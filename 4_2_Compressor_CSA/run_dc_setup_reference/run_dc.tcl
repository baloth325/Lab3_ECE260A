set top_module fir4rca_u
set rtlPath "./rtl"

# Target library (TSMC 65nm worst-case corner)
set target_library /home/linux/ieng6/ECE260A_FA26_001/public/lab3_setup/libraries/db/tcbn65gpluswc.db
set link_library "* $target_library"
set symbol_library ""

set sdc ${top_module}.sdc

# Read SystemVerilog RTL
define_design_lib WORK -path .template
analyze -format sverilog -lib WORK [glob ${rtlPath}/fir4rca_u.sv]
elaborate $top_module -lib WORK -update
current_design $top_module
link

# Read timing constraints
read_sdc $sdc
propagate_constraints

# Driving cell and output load
set_driving_cell -lib_cell BUFFD8 -pin Z [remove_from_collection [all_inputs] [get_ports clk]]
set_load 0.050 [all_outputs]

set_fix_hold [all_clocks]
set_fix_multiple_port_nets -all -buffer_constants

# Synthesize
compile_ultra -no_autoungroup -timing_high_effort_script -exact_map

# Write netlist and reports
change_names -hierarchy -rules verilog
write -format verilog -hier -output ${top_module}.out.v
write_sdc ${top_module}.out.sdc

sh mkdir -p log
report_area > log/${top_module}_area.rpt
report_power > log/${top_module}_power.rpt
report_timing -max_paths 5 > log/${top_module}_timing.rpt
report_qor > log/${top_module}_qor.rpt

set unmapped_designs [get_designs -filter "is_unmapped == true" $top_module]
if { [sizeof_collection $unmapped_designs] != 0 } {
    echo "****************************************************"
    echo "* ERROR!!!! Compile finished with unmapped logic. *"
    echo "****************************************************"
}

echo "run_dc.tcl completed successfully"
