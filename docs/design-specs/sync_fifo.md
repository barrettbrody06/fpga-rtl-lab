# Synchronous FIFO Specification

## Purpose

This synchronous FIFO temporarily stores 8-bit data when a producer and
consumer operate at different rates or at different times while sharing
one clock. It can absorb short bursts of sensor data so the receiving
processor does not need to process each value immediately.
 
Version 2 of this project will be asynchronous to solve clock-domain crossing however
V1 does not.

## Interface

Inputs:
- `clk`: 1-bit shared clock.
- `reset`: 1-bit active-high synchronous reset.
- `wr_en`: 1-bit write request.
- `wr_data`: 8-bit input value to store.
- `rd_en`: 1-bit read request.

Outputs:
- `rd_data`: 8-bit oldest value removed by an accepted read.
- `full`: 1-bit signal high when all 8 storage slots contain valid data.
- `empty`: 1-bit signal high when no valid data is stored.

## Internal State

- Memory: an 8-entry array that stores 8-bit values.
- `write_ptr`: 3-bit pointer (`logic [2:0]`) identifying the location for the next accepted write.
- `read_ptr`: 3-bit pointer (`logic [2:0]`) identifying the location for the next accepted read.
- `count`: 4-bit value (`logic [3:0]`) representing the number of valid stored values, from 0 through 8.

## Reset Behavior

On a rising clock edge when `reset = 1`:
- `read_ptr` becomes 0.
- `write_ptr` becomes 0.
- `count` becomes 0.
- `empty` becomes 1.
- `full` becomes 0.
- `rd_data` becomes 0.

The FIFO is empty after reset.

## Accepted Operations

A write is accepted on a rising edge only when `wr_en = 1` and `full = 0`.

For an accepted write:
- Store `wr_data` at `memory[write_ptr]`.
- Advance `write_ptr` to the next location, wrapping from 7 to 0.
- Increase `count` by 1 unless an accepted read occurs in the same cycle.

A read is accepted on a rising edge only when `rd_en = 1` and `empty = 0`.

For an accepted read:
- Set `rd_data` to `memory[read_ptr]`.
- Advance `read_ptr` to the next location, wrapping from 7 to 0.
- Decrease `count` by 1 unless an accepted write occurs in the same cycle.

## Full and Empty Behavior

- `empty = 1` when `count = 0`.
- `full = 1` when `count = 8`.
- A write request while full is ignored. The write pointer and count do not change.
- A read request while empty is ignored. The read pointer, count, and `rd_data` do not change.

## Simultaneous Read and Write

- In the normal state—neither empty nor full—if `wr_en = 1` and `rd_en = 1`, both operations are accepted. Both pointers advance, `rd_data` receives the oldest stored value, and count remains unchanged.
- In the empty state, if both requests occur, only the write is accepted. The read is ignored, and count becomes 1.
- In the full state, if both requests occur, only the read is accepted. The write is ignored, and count becomes 7.

## Verification Plan

The testbench will verify:
- Reset behavior.
- A single write followed by a single read.
- Multiple writes followed by reads, proving FIFO order.
- Empty behavior and ignored read attempts.
- Full behavior and ignored write attempts.
- Simultaneous read/write in normal, empty, and full states.
- Pointer wraparound after more than 8 accepted operations.
- Correct `count`, `empty`, `full`, and `rd_data` behavior after each accepted operation.