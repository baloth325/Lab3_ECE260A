set clock_cycle 0.5
set io_delay 0.05
set clock_port clk

create_clock -name clk -period $clock_cycle [get_ports $clock_port]

set_input_delay -clock [get_clocks clk] -add_delay -max $io_delay [get_ports {reset a*}]
set_output_delay -clock [get_clocks clk] -add_delay -max $io_delay [all_outputs]
