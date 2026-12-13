# UART Transmitter in Verilog

A parameterized, FSM-based UART transmitter implemented in Verilog HDL and simulated using Xilinx ISE / ISim.

## Features

- 8-bit UART data transmission
- 8N1 frame format: 1 start bit, 8 data bits, no parity, 1 stop bit
- LSB-first data transmission
- Idle line held HIGH
- FSM with `IDLE`, `START`, `DATA`, and `STOP` states
- `tx_busy` status output
- One-clock-period `tx_done` completion pulse
- Active-high asynchronous reset

## Design configuration

| Parameter | Value |
|---|---:|
| FPGA clock used for design configuration | 25 MHz |
| Target baud rate | 9600 baud |
| `CLKS_PER_BIT` | 2604 |
| Data width | 8 bits |
| Frame format | 8N1 |

```text
CLKS_PER_BIT = 25,000,000 / 9,600 = 2604.16...
```

The implementation uses 2604 clock cycles per bit, producing approximately 9600.61 baud from a 25 MHz clock.

## UART frame

1. Start bit: LOW
2. Data bits: 8 bits, least-significant bit first
3. Stop bit: HIGH

The TX line remains HIGH while the transmitter is idle.

## Repository structure

```text
UART-Transmitter-Verilog/
├── rtl/
│   └── UART_tx.v
├── testbench/
│   └── UART_tx_tb.v
├── simulation/
│   └── uart_tx_waveform.png
├── .gitignore
└── README.md
```

## Simulation

The testbench instantiates the transmitter with `CLKS_PER_BIT = 4` to shorten simulation time. This is only a simulation setting; the design's default parameter remains 2604 for the 25 MHz / 9600 baud configuration.

The testbench sends and checks these patterns:

| Test | Input byte | Purpose |
|---|---|---|
| 1 | `8'h55` | Alternating bits |
| 2 | `8'hAA` | Complementary alternating bits |
| 3 | `8'h00` | All-zero data |
| 4 | `8'hFF` | All-one data |
| 5 | `8'h41` | ASCII character A |

**Observed ISim result:** 5 tests completed, 0 errors, `ALL TESTS PASSED!`.

![UART transmitter ISim waveform and test result](simulation/uart_tx_waveform.png)

## How to run in Xilinx ISE

1. Create or open an ISE project.
2. Add `rtl/UART_tx.v` as a Verilog source.
3. Add `testbench/UART_tx_tb.v` as a simulation source.
4. Set `UART_tx_tb` as the simulation top module.
5. Run **Simulate Behavioral Model**.
6. Advance the simulation far enough to complete all five transmissions.

## Notes and limitations

- This repository contains the UART transmitter only. A UART receiver and full-duplex UART system are not included.
- The included waveform records the reported ISim test run; it is not a substitute for synthesis, timing analysis, or on-board hardware validation.
- The baud counter is 12 bits wide, sufficient for the configured value of 2604. If `CLKS_PER_BIT` is increased beyond the 12-bit counter range, the counter width should also be increased or parameterized.

## Tools

- Verilog HDL
- Xilinx ISE
- ISim
