#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
command -v iverilog >/dev/null || { echo "Install Icarus Verilog first." >&2; exit 127; }
mkdir -p build
iverilog -g2012 -Wall -s tb_fifo_smoke -o build/tb_fifo_smoke.vvp rtl/async_fifo.sv testbench/tb_fifo_smoke.sv
(cd build && vvp tb_fifo_smoke.vvp)
