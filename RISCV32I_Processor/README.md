# RV32I RISC-V Processor (Verilog)

A 32-bit, single-cycle RISC-V processor core written in Verilog HDL. The core uses separate instruction and data-memory interfaces and is intended as an educational RTL project.

For the repository overview, test instructions, CI status, and current verification coverage, see the [main README](../README.md).

## Architecture

- ISA target: RV32I base integer instruction set
- Datapath width: 32 bits
- Register file: 32 x 32-bit registers (`x0` is hardwired to zero)
- Execution model: single-cycle
- Memory interface: separate instruction input and data-memory signals
- Reset: active-high, asynchronous

## Project files

```text
RISCV32I_Processor/
├── rtl/
│   └── riscv_core.v
├── tb/
│   ├── tb_riscv_core.v
│   └── tb_rv32i_regression.v
├── sim/
│   ├── run_iverilog.bat
│   └── run_iverilog.sh
├── program.hex
├── LICENSE
└── README.md
```

## Memory interface

The core expects the instruction corresponding to `pc` on `instr`. The data-memory interface uses:

| Signal | Direction | Meaning |
|---|---|---|
| `mem_we` | output | Store request |
| `mem_be[3:0]` | output | Byte write enables |
| `mem_addr[31:0]` | output | Effective byte address |
| `mem_wdata[31:0]` | output | Aligned store data |
| `mem_rdata[31:0]` | input | Read word from data memory |

The memory model should return the aligned 32-bit word containing the effective address. For stores, apply each asserted byte enable to the corresponding byte lane.

## Verification note

The repository includes a smoke test and a directed RV32I regression test. The regression currently reports 44 successful directed checks in GitHub Actions. Passing these checks is not formal verification or a guarantee of complete RV32I compliance; see the main README for limitations and coverage details.

## License

MIT. See `LICENSE`.
