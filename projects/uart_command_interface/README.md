# UART Command Interface

A SystemVerilog project that will receive 8N1 UART commands, process them
with a small command controller, and eventually use a synchronous FIFO for
buffering.

## Current Status

- [ ] UART transmitter
- [ ] UART receiver
- [ ] UART TX/RX loopback simulation
- [ ] Command controller
- [ ] FIFO integration
- [ ] Integrated self-checking testbench
- [ ] Vivado synthesis and FPGA deployment

## Planned Behavior

The initial version will recognize two one-byte UART commands:

| Received character | Action |
|---|---|
| `1` | Set `led_out` high |
| `0` | Set `led_out` low |

## Planned Architecture

UART RX -> Synchronous FIFO -> Command Controller -> UART TX

## Repository Layout

rtl/           Synthesizable SystemVerilog modules
tb/            Simulation-only SystemVerilog testbenches
