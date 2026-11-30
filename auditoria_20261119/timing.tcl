project_open ProjectFPGAESP
create_timing_netlist
read_sdc
update_timing_netlist
report_timing -setup -npaths 5 -detail summary -file auditoria_20261119/caminhos_setup.txt
report_timing -setup -npaths 1 -detail full_path -file auditoria_20261119/pior_caminho.txt
delete_timing_netlist
project_close
