# FPGA RTL Lab

A self-directed lab for learning digital design in SystemVerilog: RTL modules
written from a written specification, then proven with self-checking
testbenches in Vivado's xsim simulator.

Each module follows the same deliberate flow — **specify, implement, verify** —
rather than coding first and eyeballing a waveform afterward.

---

## What this repository demonstrates

- **Synthesizable SystemVerilog** — `always_ff` for sequential logic,
  nonblocking assignments, explicitly defined reset behavior.
- **Self-checking verification** — testbenches assert expected values with
  `$error` and report a definitive pass, instead of relying on visual
  waveform inspection.
- **Specification-first design** — interface, internal state, reset behavior,
  and edge cases are written down before RTL is typed. See
  [`docs/design-specs/sync_fifo.md`](docs/design-specs/sync_fifo.md).
- **Incremental, reviewable Git history** — scoped commits with documentation
  kept separate from RTL changes.

---

## Modules

| Module | Description | Verification | Status |
|---|---|---|---|
| [`and_gate`](rtl/and_gate.sv) | Combinational 2-input AND | All 4 input combinations exercised | ✅ Verified |
| [`register_8bit`](rtl/register_8bit.sv) | 8-bit register, synchronous active-high reset | Reset, load, and reload checked with `$error` assertions | ✅ Verified |
| [`counter_8bit`](rtl/counter_8bit.sv) | 8-bit up-counter with enable and synchronous reset | Reset, increment, hold-while-disabled, re-enable, and re-reset all asserted | ✅ Verified |
| [`sync_fifo`](rtl/sync_fifo.sv) | 8-deep × 8-bit synchronous FIFO with `full`/`empty` flags and overflow protection | FIFO ordering, flag transitions, and rejected write-while-full all asserted | ✅ Verified |

### Verification detail

**`sync_fifo`** is the most involved module. Its [testbench](tb/tb_sync_fifo.sv) uses reusable
`write_fifo` / `read_fifo` tasks and proves, in order: that reset leaves the
FIFO empty and not full; that three values read back in the same order they
were written, confirming true FIFO ordering rather than accidental
last-in-first-out behavior; that the `full` flag asserts at exactly eight
entries; and that a ninth write to a full FIFO is silently rejected with the
FIFO left intact. That final overflow case is the one that matters most — it
proves the `wr_en && !full` guard actually protects the pointer and count
state instead of corrupting it.

All stimulus is driven on the falling clock edge so that inputs are stable
well before the design samples them on the rising edge, avoiding races
between the testbench and the DUT.

**`counter_8bit`** ([testbench](tb/tb_counter_8bit.sv)) proves six distinct behaviors in sequence: that reset forces the count to zero, that
the counter increments on consecutive enabled edges, that it *holds* its value
when `enable` is deasserted, that it resumes correctly when re-enabled, and
that reset returns it to zero from a non-zero state. The hold-and-resume case
is the one most likely to expose a bug in the enable logic.

**`register_8bit`** verifies that reset dominates the data input, that a value
loads on the clock edge after reset is released, and that a second, different
value overwrites the first — proving the register actually re-loads rather
than latching once.

---

## Repository structure

```
rtl/                    Synthesizable SystemVerilog modules
tb/                     Testbenches (simulation only)
docs/design-specs/      Written specifications, authored before RTL
docs/test-plans/        Test plans per module
scripts/                Automation scripts
sim/                    Simulation working area
waves/                  Waveform output (git-ignored)
vivado/                 Vivado project (generated output git-ignored)
```

The Vivado project references sources in `rtl/` and `tb/` by relative path, so
the project file and the source of truth never diverge.

---

## Running the simulations

Requires **Vivado** with the **xsim** simulator (project currently targets
part `xc7k70tfbv676-1`; all work to date is behavioral simulation only).

1. Open `vivado/fpga_learning_lab/fpga_learning_lab.xpr` in Vivado.
2. In the Sources panel, set the desired testbench as simulation top —
   for example `tb_counter_8bit`.
3. Run **Flow → Run Simulation → Run Behavioral Simulation**.
4. Check the Tcl console. A passing run prints a pass message and produces no
   `$error` output.

Expected output for the counter:

```
PASSED: counter_8bit passed all checks.
```

---

## Design approach

Each module begins as a written specification before any RTL is typed. The
[`sync_fifo` spec](docs/design-specs/sync_fifo.md) is the clearest example —
it defines the interface, internal state, reset behavior, accepted-operation
rules, and the three simultaneous read/write cases (normal, empty, and full)
ahead of implementation.

That ordering pays off in the design itself. Because a write is gated by
`wr_en && !full` and a read by `rd_en && !empty`, the tricky simultaneous
cases require no special-case logic: a read while empty is already rejected
by its own guard, and a write while full by its. The specification exposed
that simplification before it could become a tangle of conditionals.

## Roadmap

- **Asynchronous FIFO** — a dual-clock version addressing clock-domain
  crossing with Gray-coded pointers and multi-flop synchronizers.
- **Simulation automation** — a Tcl script to run every testbench in one
  batch rather than through the GUI.
- **Synthesis** — take a verified module through synthesis and read the
  timing report, using a real board and its official constraints.
