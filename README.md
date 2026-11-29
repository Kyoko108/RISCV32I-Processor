# RV32I RISC-V Processor

A Verilog HDL implementation of a 32-bit, single-cycle RISC-V processor, with simulation testbenches and automated GitHub Actions checks.

> **Project status:** The original smoke test and a directed regression suite currently pass in GitHub Actions. The directed suite reports **44 checks passed**. This is an educational verification milestone, not a formal proof of complete RV32I compliance.

## Features

- 32-bit single-cycle processor core
- 32 general-purpose registers; `x0` is hardwired to zero
- Separate instruction and data-memory interfaces
- Integer ALU operations, loads, stores, branches, and jumps
- Directed instruction regression with assertion-style checks
- VCD waveform output for GTKWave
- Windows batch runner and Linux/macOS shell runner
- GitHub Actions compile-and-simulate workflow

## Repository structure

```text
.
├── .github/
│   └── workflows/
│       └── iverilog.yml
└── RISCV32I_Processor/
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

## Instruction groups exercised

The directed testbench exercises representative cases from these RV32I groups:

| Group | Instructions |
|---|---|
| Register ALU | `ADD`, `SUB`, `SLL`, `SLT`, `SLTU`, `XOR`, `SRL`, `SRA`, `OR`, `AND` |
| Immediate ALU | `ADDI`, `SLTI`, `SLTIU`, `XORI`, `ORI`, `ANDI`, `SLLI`, `SRLI`, `SRAI` |
| Loads | `LB`, `LH`, `LW`, `LBU`, `LHU` |
| Stores | `SB`, `SH`, `SW` |
| Branches | `BEQ`, `BNE`, `BLT`, `BGE`, `BLTU`, `BGEU` |
| Control flow | `JAL`, `JALR` |
| Upper immediates | `LUI`, `AUIPC` |

Coverage in a directed testbench does not by itself establish full ISA compliance. Corner cases, misaligned accesses, illegal instructions, exceptions, and broader randomized testing still need additional verification.

## Run the tests

Install [Icarus Verilog](https://steveicarus.github.io/iverilog/) and ensure both `iverilog` and `vvp` are available on your PATH.

### Windows

Double-click:

```text
RISCV32I_Processor\sim\run_iverilog.bat
```

Or run it from Command Prompt. It compiles and runs both the original smoke test and the directed regression.

### Linux / macOS

From the project directory:

```bash
chmod +x sim/run_iverilog.sh
./sim/run_iverilog.sh
```

The Windows runner currently runs both testbenches. If the shell runner has not yet been updated to include the regression, compile it manually using the commands below.

### Manual commands

From `RISCV32I_Processor/`:

```bash
mkdir -p build
iverilog -g2012 -Wall -o build/smoke rtl/riscv_core.v tb/tb_riscv_core.v
vvp build/smoke
iverilog -g2012 -Wall -o build/regression rtl/riscv_core.v tb/tb_rv32i_regression.v
vvp build/regression
```

The directed regression creates `rv32i_regression.vcd`. Open it with GTKWave:

```bash
gtkwave rv32i_regression.vcd
```

## Automated verification

The workflow at `.github/workflows/iverilog.yml` installs Icarus Verilog, compiles both testbenches, and runs them on pushes and pull requests affecting the project.

[View GitHub Actions runs](https://github.com/Kyoko108/RISCV32I-Processor/actions)

## Architecture notes and limitations

This is a single-cycle educational core, not a pipelined implementation. It does not currently provide the RISC-V M extension, CSRs, privilege modes, caches, interrupts, or a complete exception/trap system. Do not assume support for untested corner cases or use it as a production CPU without further design and verification.

See [the project README](RISCV32I_Processor/README.md) for the processor interface and additional implementation notes.

## Contributing

Issues and pull requests are welcome. Useful next steps include expanding corner-case tests, adding randomized/reference-model checking, and then considering a five-stage pipeline with forwarding and hazard detection.

## License

MIT. See [LICENSE](RISCV32I_Processor/LICENSE).
