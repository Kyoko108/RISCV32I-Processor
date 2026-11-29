`timescale 1ns/1ps
// Directed RV32I instruction-level regression. Uses hierarchical register
// inspection so failures identify the exact instruction under test.
module tb_rv32i_regression;
  reg clk=0, reset=1;
  reg [31:0] instr=32'h00000013, mem_rdata=32'h80ff7f01;
  wire [31:0] pc, mem_addr, mem_wdata;
  wire mem_we;
  wire [3:0] mem_be;
  integer passed=0;
  riscv_core dut(.clk(clk),.reset(reset),.pc(pc),.instr(instr),
    .mem_we(mem_we),.mem_be(mem_be),.mem_addr(mem_addr),
    .mem_wdata(mem_wdata),.mem_rdata(mem_rdata));
  always #5 clk=~clk;

  function [31:0] enc_r;
    input [6:0] f7; input [4:0] s2,s1; input [2:0] f3; input [4:0] d;
    begin enc_r={f7,s2,s1,f3,d,7'h33}; end
  endfunction
  function [31:0] enc_i;
    input [11:0] imm; input [4:0] s1; input [2:0] f3; input [4:0] d; input [6:0] op;
    begin enc_i={imm,s1,f3,d,op}; end
  endfunction
  function [31:0] enc_s;
    input [11:0] imm; input [4:0] s2,s1; input [2:0] f3;
    begin enc_s={imm[11:5],s2,s1,f3,imm[4:0],7'h23}; end
  endfunction
  function [31:0] enc_b;
    input [12:0] off; input [4:0] s2,s1; input [2:0] f3;
    begin enc_b={off[12],off[10:5],s2,s1,f3,off[4:1],off[11],7'h63}; end
  endfunction
  function [31:0] enc_j;
    input [20:0] off; input [4:0] d;
    begin enc_j={off[20],off[10:1],off[11],off[19:12],d,7'h6f}; end
  endfunction
  function [31:0] enc_u;
    input [19:0] imm; input [4:0] d; input [6:0] op;
    begin enc_u={imm,d,op}; end
  endfunction

  task tick;
    begin @(posedge clk); #1; end
  endtask
  task issue;
    input [31:0] word;
    begin instr=word; #1; tick; end
  endtask
  task expect_reg;
    input [4:0] r; input [31:0] expected; input [160*8-1:0] label;
    begin
      if (dut.regs[r] !== expected)
        $fatal(1,"FAIL %0s: x%0d expected %08x got %08x",label,r,expected,dut.regs[r]);
      passed=passed+1;
    end
  endtask
  task expect_pc;
    input [31:0] expected; input [160*8-1:0] label;
    begin
      if (pc !== expected) $fatal(1,"FAIL %0s: PC expected %08x got %08x",label,expected,pc);
      passed=passed+1;
    end
  endtask

  initial begin
    #2; reset=1; #10; reset=0; #1;
    // Immediate arithmetic and logical operations.
    issue(enc_i(12'd10,0,3'b000,1,7'h13)); expect_reg(1,10,"ADDI");
    issue(enc_i(12'd3,1,3'b000,2,7'h13)); expect_reg(2,13,"ADDI dependency");
    issue(enc_i(12'hfff,1,3'b000,3,7'h13)); expect_reg(3,9,"ADDI -1");
    issue(enc_i(12'd7,1,3'b111,4,7'h13)); expect_reg(4,2,"ANDI");
    issue(enc_i(12'd5,1,3'b110,5,7'h13)); expect_reg(5,15,"ORI");
    issue(enc_i(12'd15,1,3'b100,6,7'h13)); expect_reg(6,5,"XORI");
    issue(enc_i(12'd1,1,3'b001,7,7'h13)); expect_reg(7,20,"SLLI");
    issue(enc_i(12'd1,1,3'b101,8,7'h13)); expect_reg(8,5,"SRLI");
    issue(enc_i(12'h401,1,3'b101,9,7'h13)); expect_reg(9,5,"SRAI");
    issue(enc_i(12'd11,1,3'b010,10,7'h13)); expect_reg(10,1,"SLTI");
    issue(enc_i(12'd11,1,3'b011,11,7'h13)); expect_reg(11,1,"SLTIU");

    // Register-register ALU operations.
    issue(enc_r(0,2,1,3'b000,12)); expect_reg(12,23,"ADD");
    issue(enc_r(7'h20,2,1,3'b000,13)); expect_reg(13,4294967293,"SUB");
    issue(enc_r(0,2,1,3'b111,14)); expect_reg(14,8,"AND");
    issue(enc_r(0,2,1,3'b110,15)); expect_reg(15,15,"OR");
    issue(enc_r(0,2,1,3'b100,16)); expect_reg(16,7,"XOR");
    issue(enc_r(0,4,1,3'b001,17)); expect_reg(17,40,"SLL");
    issue(enc_r(0,4,1,3'b101,18)); expect_reg(18,2,"SRL");
    issue(enc_r(7'h20,4,1,3'b101,19)); expect_reg(19,2,"SRA");
    issue(enc_i(12'hfff,0,3'b000,20,7'h13)); // x20 = -1
    issue(enc_r(0,20,1,3'b010,21)); expect_reg(21,0,"SLT positive vs -1");
    issue(enc_r(0,20,1,3'b011,22)); expect_reg(22,1,"SLTU positive vs unsigned max");

    // Upper immediates. AUIPC result is based on the PC of its own instruction.
    issue(enc_u(20'h12345,23,7'h37)); expect_reg(23,32'h12345000,"LUI");
    begin : auipc_test
      reg [31:0] before_pc;
      before_pc=pc;
      issue(enc_u(20'h00002,24,7'h17));
      expect_reg(24,before_pc+32'h2000,"AUIPC");
    end

    // Loads use the provided aligned data word; exercise signed/unsigned lanes.
    issue(enc_i(12'd0,0,3'b000,25,7'h03)); expect_reg(25,32'h00000001,"LB byte0");
    issue(enc_i(12'd1,0,3'b000,26,7'h03)); expect_reg(26,32'h0000007f,"LB byte1");
    issue(enc_i(12'd2,0,3'b000,27,7'h03)); expect_reg(27,32'hffffffff,"LB byte2");
    issue(enc_i(12'd3,0,3'b100,28,7'h03)); expect_reg(28,32'h00000080,"LBU byte3");
    issue(enc_i(12'd0,0,3'b001,29,7'h03)); expect_reg(29,32'h00007f01,"LH low");
    issue(enc_i(12'd2,0,3'b101,30,7'h03)); expect_reg(30,32'h000080ff,"LHU high");
    issue(enc_i(12'd0,0,3'b010,31,7'h03)); expect_reg(31,32'h80ff7f01,"LW");

    // Store interface checks are combinational before the active clock edge.
    instr=enc_s(12'd1,2,0,3'b000); #1;
    if (!mem_we || mem_be!==4'b0010 || mem_addr!==1 || mem_wdata!==32'h00000d00)
      $fatal(1,"FAIL SB interface: we=%b be=%b addr=%h data=%h",mem_we,mem_be,mem_addr,mem_wdata);
    passed=passed+1; tick;
    instr=enc_s(12'd2,2,0,3'b001); #1;
    if (!mem_we || mem_be!==4'b1100 || mem_addr!==2 || mem_wdata!==32'h000d0000)
      $fatal(1,"FAIL SH interface: we=%b be=%b addr=%h data=%h",mem_we,mem_be,mem_addr,mem_wdata);
    passed=passed+1; tick;
    instr=enc_s(12'd4,2,0,3'b010); #1;
    if (!mem_we || mem_be!==4'b1111 || mem_wdata!==13)
      $fatal(1,"FAIL SW interface");
    passed=passed+1; tick;
    instr=enc_i(12'd0,0,3'b000,0,7'h13); #1;
    if (mem_we) $fatal(1,"FAIL: mem_we asserted for non-store");
    passed=passed+1; tick;

    // Branches: taken BEQ, not-taken BNE, signed and unsigned comparisons.
    begin : beq_test reg [31:0] p; p=pc; issue(enc_b(13'd8,1,1,3'b000)); expect_pc(p+8,"BEQ taken"); end
    begin : bne_test reg [31:0] p; p=pc; issue(enc_b(13'd8,1,1,3'b001)); expect_pc(p+4,"BNE not taken"); end
    begin : blt_test reg [31:0] p; p=pc; issue(enc_b(13'd8,1,20,3'b100)); expect_pc(p+4,"BLT signed not taken"); end
    begin : bge_test reg [31:0] p; p=pc; issue(enc_b(13'd8,20,1,3'b101)); expect_pc(p+4,"BGE signed not taken"); end
    begin : bltu_test reg [31:0] p; p=pc; issue(enc_b(13'd8,1,20,3'b110)); expect_pc(p+8,"BLTU unsigned taken"); end
    begin : bgeu_test reg [31:0] p; p=pc; issue(enc_b(13'd8,20,1,3'b111)); expect_pc(p+8,"BGEU unsigned taken"); end

    // JAL writes return address and redirects PC.
    begin : jal_test
      reg [31:0] oldpc;
      oldpc=pc; issue(enc_j(21'd8,3));
      expect_reg(3,oldpc+4,"JAL link"); expect_pc(oldpc+8,"JAL target");
    end
    // JALR clears target bit zero and writes PC+4.
    begin : jalr_test
      reg [31:0] oldpc;
      issue(enc_i(12'd1,1,3'b000,4,7'h13)); // x4=11
      oldpc=pc; issue(enc_i(12'd0,4,3'b000,5,7'h67));
      expect_reg(5,oldpc+4,"JALR link"); expect_pc(10,"JALR target aligned");
    end
    if (dut.regs[0] !== 0) $fatal(1,"FAIL x0 invariant");
    $display("PASS: %0d directed RV32I checks passed.",passed);
    $finish;
  end

  initial begin
    $dumpfile("rv32i_regression.vcd"); $dumpvars(0,tb_rv32i_regression);
    #20000; $fatal(1,"FAIL: regression timeout");
  end
endmodule
