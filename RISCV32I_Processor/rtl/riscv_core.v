`timescale 1ns/1ps
// Minimal, modular, single-cycle RV32I processor core.
// Instruction memory and data memory are external to the core.
module riscv_core (
    input  wire        clk,
    input  wire        reset,
    output reg  [31:0] pc,
    input  wire [31:0] instr,
    output wire        mem_we,
    output wire [3:0]  mem_be,
    output wire [31:0] mem_addr,
    output wire [31:0] mem_wdata,
    input  wire [31:0] mem_rdata
);

    reg [31:0] regs [0:31];
    integer i;

    wire [6:0] opcode = instr[6:0];
    wire [4:0] rd     = instr[11:7];
    wire [2:0] funct3 = instr[14:12];
    wire [4:0] rs1    = instr[19:15];
    wire [4:0] rs2    = instr[24:20];
    wire [6:0] funct7 = instr[31:25];

    wire [31:0] a = (rs1 == 0) ? 32'b0 : regs[rs1];
    wire [31:0] b = (rs2 == 0) ? 32'b0 : regs[rs2];

    reg [31:0] imm;
    reg [31:0] alu_result;
    reg [31:0] store_data;
    reg [3:0]  byte_enable;
    reg        do_write;
    reg        reg_write;
    reg [31:0] writeback;
    reg [31:0] next_pc;
    reg        take_branch;
    reg [31:0] load_value;
    reg [4:0]  shamt;

    assign mem_we    = do_write;
    assign mem_be    = byte_enable;
    assign mem_addr = alu_result;
    assign mem_wdata = store_data;

    // Immediate generation for all five RV32I immediate formats.
    always @* begin
        case (opcode)
            7'b0010011, 7'b0000011, 7'b1100111:
                imm = {{20{instr[31]}}, instr[31:20]}; // I
            7'b0100011:
                imm = {{20{instr[31]}}, instr[31:25], instr[11:7]}; // S
            7'b1100011:
                imm = {{19{instr[31]}}, instr[31], instr[7],
                       instr[30:25], instr[11:8], 1'b0}; // B
            7'b0110111, 7'b0010111:
                imm = {instr[31:12], 12'b0}; // U
            7'b1101111:
                imm = {{11{instr[31]}}, instr[31], instr[19:12],
                       instr[20], instr[30:21], 1'b0}; // J
            default: imm = 32'b0;
        endcase
    end

    // ALU. Arithmetic right shift is explicitly signed.
    always @* begin
        shamt = (opcode == 7'b0010011) ? instr[24:20] : b[4:0];
        alu_result = 32'b0;
        case (opcode)
            7'b0110011: begin // R-type
                case (funct3)
                    3'b000: alu_result = (funct7[5]) ? a - b : a + b;
                    3'b001: alu_result = a << shamt;
                    3'b010: alu_result = ($signed(a) < $signed(b)) ? 1 : 0;
                    3'b011: alu_result = (a < b) ? 1 : 0;
                    3'b100: alu_result = a ^ b;
                    3'b101: alu_result = (funct7[5]) ? $signed(a) >>> shamt : a >> shamt;
                    3'b110: alu_result = a | b;
                    3'b111: alu_result = a & b;
                endcase
            end
            7'b0010011: begin // I-type ALU
                case (funct3)
                    3'b000: alu_result = a + imm;
                    3'b010: alu_result = ($signed(a) < $signed(imm)) ? 1 : 0;
                    3'b011: alu_result = (a < imm) ? 1 : 0;
                    3'b100: alu_result = a ^ imm;
                    3'b110: alu_result = a | imm;
                    3'b111: alu_result = a & imm;
                    3'b001: alu_result = a << shamt;
                    3'b101: alu_result = (instr[30]) ? $signed(a) >>> shamt : a >> shamt;
                endcase
            end
            7'b0000011, 7'b0100011, 7'b1100111:
                alu_result = a + imm;
            7'b0110111:
                alu_result = imm; // LUI
            7'b0010111:
                alu_result = pc + imm; // AUIPC
            default: alu_result = a + b;
        endcase
    end

    // Branch comparison and control flow.
    always @* begin
        take_branch = 1'b0;
        if (opcode == 7'b1100011) begin
            case (funct3)
                3'b000: take_branch = (a == b);
                3'b001: take_branch = (a != b);
                3'b100: take_branch = ($signed(a) < $signed(b));
                3'b101: take_branch = ($signed(a) >= $signed(b));
                3'b110: take_branch = (a < b);
                3'b111: take_branch = (a >= b);
                default: take_branch = 1'b0;
            endcase
        end
    end

    // Assert the external write strobe only for legal RV32I stores.
    // Keeping this separate from byte-lane generation avoids an undriven
    // control signal and prevents writes for non-store instructions.
    always @* begin
        do_write = 1'b0;
        if (opcode == 7'b0100011) begin
            case (funct3)
                3'b000, 3'b001, 3'b010: do_write = 1'b1; // SB, SH, SW
                default: do_write = 1'b0;
            endcase
        end
    end

    // Byte/halfword/word store lane selection.
    always @* begin
        byte_enable = 4'b0000;
        store_data = 32'b0;
        if (opcode == 7'b0100011) begin
            case (funct3)
                3'b000: begin
                    byte_enable = 4'b0001 << alu_result[1:0];
                    store_data = b << (8 * alu_result[1:0]);
                end
                3'b001: begin
                    byte_enable = alu_result[1] ? 4'b1100 : 4'b0011;
                    store_data = b << (16 * alu_result[1]);
                end
                3'b010: begin
                    byte_enable = 4'b1111;
                    store_data = b;
                end
                default: begin
                    byte_enable = 4'b0000;
                    store_data = 32'b0;
                end
            endcase
        end
    end

    // Load formatting and sign extension.
    always @* begin
        case (funct3)
            3'b000: begin // LB
                case (alu_result[1:0])
                    2'd0: load_value = {{24{mem_rdata[7]}}, mem_rdata[7:0]};
                    2'd1: load_value = {{24{mem_rdata[15]}}, mem_rdata[15:8]};
                    2'd2: load_value = {{24{mem_rdata[23]}}, mem_rdata[23:16]};
                    default: load_value = {{24{mem_rdata[31]}}, mem_rdata[31:24]};
                endcase
            end
            3'b001: load_value = alu_result[1] ?
                                  {{16{mem_rdata[31]}}, mem_rdata[31:16]} :
                                  {{16{mem_rdata[15]}}, mem_rdata[15:0]}; // LH
            3'b010: load_value = mem_rdata; // LW
            3'b100: begin // LBU
                case (alu_result[1:0])
                    2'd0: load_value = {24'b0, mem_rdata[7:0]};
                    2'd1: load_value = {24'b0, mem_rdata[15:8]};
                    2'd2: load_value = {24'b0, mem_rdata[23:16]};
                    default: load_value = {24'b0, mem_rdata[31:24]};
                endcase
            end
            3'b101: load_value = alu_result[1] ?
                                  {16'b0, mem_rdata[31:16]} :
                                  {16'b0, mem_rdata[15:0]}; // LHU
            default: load_value = mem_rdata;
        endcase
    end

    // Writeback selection.
    always @* begin
        reg_write = 1'b0;
        writeback = alu_result;
        case (opcode)
            7'b0110011, 7'b0010011, 7'b0110111, 7'b0010111:
                reg_write = 1'b1;
            7'b0000011: begin
                reg_write = 1'b1;
                writeback = load_value;
            end
            7'b1101111, 7'b1100111: begin
                reg_write = 1'b1;
                writeback = pc + 4;
            end
            default: reg_write = 1'b0;
        endcase
    end

    // Program counter update.
    always @* begin
        next_pc = pc + 4;
        if (opcode == 7'b1100011 && take_branch)
            next_pc = pc + imm;
        else if (opcode == 7'b1101111)
            next_pc = pc + imm;
        else if (opcode == 7'b1100111)
            next_pc = (a + imm) & 32'hffff_fffe;
    end

    // Synchronous state update. x0 is permanently zero.
    always @(posedge clk or posedge reset) begin
        if (reset) begin
            pc <= 32'b0;
            for (i = 0; i < 32; i = i + 1)
                regs[i] <= 32'b0;
        end else begin
            pc <= next_pc;
            if (reg_write && rd != 0)
                regs[rd] <= writeback;
            regs[0] <= 32'b0;
        end
    end

endmodule
