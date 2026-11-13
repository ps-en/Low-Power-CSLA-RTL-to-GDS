current_design csa_top

create_clock -name v_clk -period 5.0

set_input_delay -max 1.0 -clock v_clk [all_inputs]
set_input_delay -min 0.1 -clock v_clk [all_inputs]

set_output_delay -max 1.0 -clock v_clk [all_outputs]
set_output_delay -min 0.1 -clock v_clk [all_outputs]

set_input_transition 0.1 [all_inputs]
set_load 0.05 [all_outputs]

set_max_fanout 20 [current_design]
set_max_transition 1.5 [current_design]
