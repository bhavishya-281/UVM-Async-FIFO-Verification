# UVM Verification of an Asynchronous FIFO

Independent read/write clock FIFO and modular UVM test environment reconstructed from the CV specification with AI assistance in December 2026. This is a new reference implementation, not a recovered original project.

## RTL
- Parameterized data width and power-of-two depth; default 8-bit x 16.
- Binary pointers and Gray-coded crossing pointers with two-flop synchronizers.
- Registered full/empty flags; overflow/underflow attempts ignored.
- First-word fall-through asynchronous read port; data valid while empty is low.

## Verification architecture
- Active read and write agents: sequencer, driver, monitor.
- Independent directed and randomized traffic sequences.
- Two analysis ports into a queue-based golden scoreboard.
- Covergroups crossing request enable with blocked/full/empty flags.
- SVA for local Gray transitions, blocked pointer stability and increment correctness.
- Standalone non-UVM RTL smoke test for basic functionality.

## Files
- `rtl/async_fifo.sv`
- `testbench/fifo_if.sv`, `fifo_pkg.sv`, `fifo_assertions.sv`, `tb_top.sv`
- `testbench/tb_fifo_smoke.sv`
- `simulation/run.sh` – Icarus smoke test
- `simulation/run_questa.do` – UVM simulator run script
- `docs/architecture.md`

### Basic RTL smoke test
```sh
bash simulation/run.sh
```

### UVM regression (Questa/ModelSim with a compatible UVM installation)
```sh
vsim -c -do simulation/run_questa.do
```
The script assumes the simulator ships a usable precompiled `uvm_pkg` and can locate `uvm_macros.svh`. Adjust the library and include path if required. Run additional seeds by passing the appropriate simulator seed switch or changing the script.

**Verification status:** Neither smoke test nor UVM regression has been run here. No coverage percentage or assertion-pass result is claimed. The testbench is an authored starting point for verification, not a certified CDC implementation.
