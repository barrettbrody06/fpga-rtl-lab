# UART Transmitter Specification

## Purpose

`uart_tx` converts one parallel 8-bit value into a serial 8N1 UART frame on a
single output line. It is the transmit half of the UART command interface and
will eventually be fed by a synchronous FIFO.

The module owns no buffering. It accepts one byte at a time and is unavailable
until that byte has been fully transmitted. Buffering is the producer's
responsibility, which is why a FIFO sits in front of it in the wider design.

## Frame Format

8N1: 8 data bits, no parity, 1 stop bit.

```
idle ──1──┐start│ d0 │ d1 │ d2 │ d3 │ d4 │ d5 │ d6 │ d7 │stop├──1── idle
          └──0──┘                                          └─1─┘
```

- The line rests high. The falling edge into the start bit is the receiver's
  only timing reference, which is why idle must be high and the start bit low.
- Data is sent **LSB first**: `data_bus[0]` leaves immediately after the start bit.
- The start and stop bits each occupy a full bit time, so one byte costs
  **10 bit times**, not 8.

## Parameters

- `CLK_FREQ`: input clock frequency in Hz. Default 50_000_000.
- `BAUD_RATE`: target baud rate. Default 115_200.
- `CLK_PER_BIT`: derived, `(CLK_FREQ + BAUD_RATE/2) / BAUD_RATE`. The
  `+ BAUD_RATE/2` rounds to nearest instead of truncating. At the defaults this
  is 434, giving 115,207 baud — 0.006% error, definitly inside UART's tolerance which is around 2.5%.

One byte takes `10 * CLK_PER_BIT` = 4340 clock cycles = 86.8 us at
the default settings.

## Interface

Inputs:
- `clk`: 1-bit clock.
- `reset`: 1-bit active-high synchronous reset.
- `data_bus`: 8-bit parallel value to transmit.
- `valid`: 1-bit request from the producer meaning "`data_bus` is a byte I want sent."

Outputs:
- `tx_data`: 1-bit serial output line.
- `ready`: 1-bit status, high when the module can accept a byte on this clock edge.

## Handshake Contract

A byte transfers on any rising clock edge where `valid && ready` are both high.
Both sides evaluate the same condition on the same edge, so neither has to wait
to observe a status change.

- While `ready` is low, `valid` is **ignored entirely**. The byte is not queued,
  not buffered, and not remembered.
- The producer must hold `valid` high until a transfer occurs, and must
  **deassert `valid` after the transfer**. Leaving `valid` parked high means the
  module will return to IDLE 10 bit times later, see it still asserted, and
  transmit the same byte again.
- `data_bus` must be held stable for any cycle in which `valid` is high.

## Internal State

- `frame`: 10-bit shift register (`logic [9:0]`) holding the complete frame.
  Loaded as `{1'b1, data_bus, 1'b0}` — stop bit at `frame[9]`, `data_bus[7:0]`
  at `frame[8:1]`, start bit at `frame[0]`.
  Because `frame[0]` transmits first and the register shifts right, the
  natural bit order needs no reversal: `frame[1]` is `data_bus[0]`, the LSB.
- `baud_cnt`: `logic [$clog2(CLK_PER_BIT)-1:0]` (9 bits at defaults), counting
  0 through `CLK_PER_BIT-1` within one bit time.
- `bit_cnt`: `logic [$clog2(10)-1:0]` (4 bits), identifying which of the 10 bit
  times is in progress.
- `state`: `typedef enum logic {IDLE, BUSY} state_t`.

`tx_data` is driven directly from `frame[0]` — a flop output with no logic in
between, so it cannot glitch between states.

## Reset Behavior

On a rising clock edge with `reset = 1`:
- `frame` becomes all ones (`10'b11_1111_1111`).
- `baud_cnt` becomes 0.
- `bit_cnt` becomes 0.
- `state` becomes `IDLE`.

`frame` resets to all ones rather than zero for two reasons. First, `tx_data` is
`frame[0]`, and a low line is exactly what a start bit looks like — resetting
low would inject a phantom byte, or a break condition if held. Second, all-ones
is precisely the state the register reaches after a frame finishes draining, so
reset and "just finished sending" are the same well-defined idle condition
rather than two separate cases.

## Accepted Operations

A byte is accepted on a rising clock edge when `valid && ready`. On that edge:
- `frame` loads `{1'b1, data_bus, 1'b0}`.
- `baud_cnt` and `bit_cnt` become 0.
- `state` becomes `BUSY`.

The start bit is therefore already on the line during the first bit time; no
separate LOAD or START state is required.

## Transmission

While `state == BUSY`, `baud_cnt` increments every clock. When
`baud_cnt == CLK_PER_BIT - 1` — the last cycle of the bit time, not
`CLK_PER_BIT`, which would stretch every bit by one cycle — three things happen
on that single edge:

1. `frame` shifts right by one, with `1'b1` fed in at `frame[9]`.
2. `baud_cnt` returns to 0.
3. `bit_cnt` increments, unless it is already 9.

When that edge occurs with `bit_cnt == 9`, the stop bit has been on the line for
a full bit time, so `state` returns to `IDLE` and `bit_cnt` returns to 0.

Feeding `1'b1` in at the top means that after ten shifts the register has
refilled with ones, leaving `tx_data` high at idle with no explicit
return-to-idle logic. The fill value and the rest value are the same by design.

## Verification Plan

Simulate with reduced parameters (for example `CLK_FREQ = 1_000_000`,
`BAUD_RATE = 100_000`, giving `CLK_PER_BIT = 10`) so a frame costs 100 cycles
instead of 4340. The parameter arithmetic is identical; only the runtime
changes. At least one test should also run at the default parameters to prove
the real `CLK_PER_BIT` works.

Checks, each with a `$error` assertion:

1. **Reset**: after reset, `tx_data` is high and `ready` is high.
2. **Idle**: with `valid` low for many bit times, `tx_data` never leaves high.
3. **Frame content**: transmit a byte with no symmetry (`8'hA5`) and sample
   `tx_data` at the midpoint of each of the 10 bit times. Expect start `0`, then
   `data_bus[0]` through `data_bus[7]` in that order, then stop `1`. Sampling
   mid-bit rather than at the edges is what a real receiver does and avoids
   races with the transmitter's own transitions.
4. **Bit order**: the previous check must fail if the frame is built backwards.
   `8'hA5` is chosen because it is not a palindrome, so a reversed frame is
   detectable. `8'hFF` or `8'h00` would pass either way and prove nothing.
5. **Timing**: each bit level holds for exactly `CLK_PER_BIT` clocks — verify a
   full byte takes exactly `10 * CLK_PER_BIT` cycles from acceptance to `ready`
   reasserting.
6. **Busy rejection**: assert `valid` with a different byte mid-frame. Expect the
   in-flight frame to complete uncorrupted and the second byte to be discarded.
7. **No duplicate send**: hold `valid` high continuously across a full frame,
   then confirm the behavior matches the contract above — this is the test that
   documents what a careless producer gets.
8. **Back-to-back**: transmit two different bytes in sequence, deasserting
   `valid` between them, and check both frames are correct.

## Resolved: `ready` During Reset

`state` is `IDLE` during reset, so a bare `ready = (state == IDLE)` would read
high while `reset` is asserted, even though the reset branch of the `always_ff`
means no byte can actually be captured. A producer that trusted `ready` would
believe a transfer occurred when it did not.

Decision: qualify the output, `ready = (state == IDLE) && !reset`. `ready` is
therefore low for the whole time `reset` is high, and the producer never sees a
false acceptance.
