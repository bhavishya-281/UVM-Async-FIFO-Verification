onerror {quit -code 1}
if {![file exists work]} {vlib work}
vlog -sv rtl/async_fifo.sv testbench/fifo_if.sv testbench/fifo_pkg.sv testbench/fifo_assertions.sv testbench/tb_top.sv
vsim -voptargs=+acc -sv_seed 1 work.tb_top
run -all
quit -f
