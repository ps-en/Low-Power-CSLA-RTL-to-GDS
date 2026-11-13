set_attribute library /home/buet/Downloads/digital/90nm/dig/lib/slow.lib
file mkdir sm_fzf

read_hdl -v2001 fzf_csa.v
elaborate csa_top
read_sdc constraints_top.sdc

synthesize -to_mapped -effort medium

report timing > sm_fzf/fzf_timing.rpt
report power  > sm_fzf/fzf_power.rpt
report area   > sm_fzf/fzf_area.rpt
report gates  > sm_fzf/fzf_gates.rpt
report messages > sm_fzf/fzf_messages.rpt

write_hdl -mapped > fzf_netlist.v
write_sdc > fzf_out.sdc
gui_show

