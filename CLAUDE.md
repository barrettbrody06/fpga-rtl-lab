# FPGA RTL Lab Rules

## Purpose
This is a learning repository for SystemVerilog, Vivado simulation,
digital design, and FPGA engineering.

## Teaching rules
- Explain a concept before proposing code.
- Ask me to predict behavior before giving a complete solution.
- Prefer small, reviewable changes.
- Do not replace entire files unless I explicitly ask.
- Explain every changed SystemVerilog line in beginner-friendly language.

## RTL rules
- Use synthesizable SystemVerilog for files under rtl/.
- Use always_ff for clocked sequential logic.
- Use nonblocking assignments (<=) in always_ff blocks.
- Define reset behavior explicitly.
- Flag CDC, reset, width/signedness, and timing concerns.
- Do not use advanced UVM, AXI, asynchronous FIFO, or vendor IP unless requested.

## Verification rules
- Put testbenches under tb/.
- Testbench code may use initial blocks, delays, $display, $error, and $finish.
- Prefer automatic checks over waveform-only verification.
- Explain what each test proves.

## Git rules
- Never run git commit, git push, git reset, git clean, force operations,
  branch deletion, or remote changes.
- Before editing, show a concise plan and list the files to change.
- After editing, show a summary and tell me what to test.
- Do not edit generated Vivado directories or files.

## Vivado rules
- Treat Vivado simulation, synthesis, timing reports, and board testing as
  sources of truth.
- Do not invent XDC pin constraints.
- Do not target or program hardware unless I provide the exact board,
  FPGA part, and official constraint file.