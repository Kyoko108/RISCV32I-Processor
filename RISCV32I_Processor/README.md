# RV32I RISC-V Processor (Verilog)

A modular, single-cycle 32-bit RISC-V processor core written in Verilog HDL.
The core uses separate external instruction and data memory interfaces, making
it straightforward to connect to FPGA block RAM, simulation memories, or a
larger SoC.

## Architecture

- ISA target: RV32I base integer instruction set
- Datapath width: 32 bits
- Register file: 32 x 32-bit registers (`x0` is hardwired to zero)
- Execution model: single-cycle
- Memory interface: separate instruction input and data-memory signals
- Reset: active-high, asynchronous

## Repository layout

```text
RISCV32I_Processor/
├── rtl/
│   └── riscv_core.v
├── tb/
│   └── tb_riscv_core.v
├── sim/
│   └── run_iverilog.sh
├── program.hex
├── LICENSE
└── README.md
```

## Implemented instruction groups

The core includes the common RV32I integer instruction groups:

- R-type ALU: `ADD`, `SUB`, `SLL`, `SLT`, `SLTU`, `XOR`, `SRL`, `SRA`, `OR`, `AND`
- I-type ALU: `ADDI`, `SLTI`, `SLTIU`, `XORI`, `ORI`, `ANDI`, `SLLI`, `SRLI`, `SRAI`
- Loads: `LB`, `LH`, `LW`, `LBU`, `LHU`
- Stores: `SB`, `SH`, `SW`
- Branches: `BEQ`, `BNE`, `BLT`, `BGE`, `BLTU`, `BGEU`
- Control flow: `JAL`, `JALR`
- Upper immediates: `LUI`, `AUIPC`

This is an educational baseline, not a formally verified or production CPU.
The current implementation does not include the M extension, CSRs, exceptions,
interrupts, caches, privilege modes, or a pipelined datapath. Misaligned memory
accesses and illegal-instruction traps are not implemented.

## Run the simulation

### Option A: Icarus Verilog

Install Icarus Verilog, then run:

```bash
chmod +x sim/run_iverilog.sh
./sim/run_iverilog.sh
```

Expected output:

```text
PASS: RV32I core smoke test completed successfully.
x1=5 x2=7 x3=12 x4=12 x5=42 MEM[0]=12
```

A waveform file named `riscv_core.vcd` is generated in the project directory.
Open it with GTKWave:

```bash
gtkwave riscv_core.vcd
```

### Option B: Manual compile

```bash
iverilog -g2012 -Wall -o riscv_test rtl/riscv_core.v tb/tb_riscv_core.v
vvp riscv_test
```

## Memory interface

The core expects the instruction corresponding to `pc` on `instr`.
The data memory interface is:

| Signal | Direction | Meaning |
|---|---|---|
| `mem_we` | output | Store request |
| `mem_be[3:0]` | output | Byte write enables |
| `mem_addr[31:0]` | output | Effective byte address |
| `mem_wdata[31:0]` | output | Aligned store data |
| `mem_rdata[31:0]` | input | Read word from data memory |

The memory model should return the aligned 32-bit word containing `mem_addr`.
For stores, apply each asserted byte enable to the corresponding byte lane.

## Upload to GitHub

1. Create a new repository on GitHub, for example `RISCV32I-Processor`.
2. Extract this project folder.
3. Open a terminal inside the extracted folder.
4. Run:

```bash
git init
git add .
git commit -m "Add RV32I single-cycle RISC-V processor"
git branch -M main
git remote add origin https://github.com/YOUR-USERNAME/RISCV32I-Processor.git
git push -u origin main
```

Replace `YOUR-USERNAME` with your GitHub username.

## Suggested future upgrades

1. Add a five-stage pipeline (IF, ID, EX, MEM, WB).
2. Add forwarding and hazard detection.
3. Add exception and interrupt handling.
4. Add a UART and memory-mapped GPIO peripheral.
5. Add FPGA constraints and a board-specific top module.
6. Add assembler-generated test programs and an automated regression suite.

## License

MIT. See `LICENSE`.
