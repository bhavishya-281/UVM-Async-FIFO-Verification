# FIFO + Verification Architecture

```mermaid
flowchart LR
 WS[Write sequence] --> WA[Write agent]
 RS[Read sequence] --> RA[Read agent]
 WA --> DUT[Dual-clock FIFO]
 RA --> DUT
 DUT --> WM[Write monitor]
 DUT --> RM[Read monitor]
 WM --> SB[Golden queue scoreboard]
 RM --> SB
 DUT --> SVA[Pointer safety assertions]
 WM --> FC[Functional coverage]
 RM --> FC
```

## CDC approach

Binary pointers index the memory. The pointers include one extra wrap bit; Gray encoding changes one local source bit per increment. Each crossing uses two destination-clock synchronizer stages. Full compares the next write Gray pointer with the synchronized read pointer with its top two bits inverted; empty compares the next read Gray pointer with the synchronized write pointer. Flags are conservative due to synchronization delay. AW must be at least 2. Assert both resets before traffic and coordinate their deassertion; independent mid-traffic resets are outside this design's contract.

The RTL exposes its current front word combinationally (first-word fall-through). A read consumes data only on an rclk edge with read enable and !empty. A write is accepted only on a wclk edge with write enable and !full. This memory style is suitable for an educational register-array or distributed-memory implementation; block-RAM inference may need separate registered read logic.

## Intended tests
- Directed fill/drain, blocked full/empty attempts.
- Pointer wrap-around and ordering.
- Independent randomized simultaneous traffic; final drain.
- Coverage of request/flag combinations; scoreboard mismatch detection.
- SVA checks local Gray one-bit-or-no-bit changes; destination pointers may legitimately skip Gray states, so the same assertion must not be applied to the synchronized destination pointer.

The UVM test uses a fixed 16-deep, 8-bit design and noncoincident rising clock edges to simplify scoreboard ordering. It does not model analog metastability or perform static CDC/timing analysis. For hardware use, constrain the Gray-pointer crossing skew and run tool-specific CDC checks.
