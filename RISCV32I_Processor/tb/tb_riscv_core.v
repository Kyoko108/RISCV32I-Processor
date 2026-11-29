`timescale 1ns/1ps
module tb_riscv_core;
    reg clk = 0;
    reg reset = 1;
    wire [31:0] pc;
    reg [31:0] instr;
    wire mem_we;
    wire [3:0] mem_be;
    wire [31:0] mem_addr, mem_wdata;
    reg [31:0] mem_rdata;

    reg [31:0] imem [0:63];
    reg [31:0] dmem [0:63];
    integer k;
    integer cycles;

    riscv_core dut (
        .clk(clk), .reset(reset), .pc(pc), .instr(instr),
        .mem_we(mem_we), .mem_be(mem_be), .mem_addr(mem_addr),
        .mem_wdata(mem_wdata), .mem_rdata(mem_rdata)
    );

    always #5 clk = ~clk;

    // Combinational instruction/data memory model.
    always @* begin
        instr = imem[pc[7:2]];
        mem_rdata = dmem[mem_addr[7:2]];
    end

    // Byte-enable writes to data memory.
    always @(posedge clk) begin
        if (!reset && mem_we) begin
            for (k = 0; k < 4; k = k + 1)
                if (mem_be[k])
                    dmem[mem_addr[7:2]][8*k +: 8] <= mem_wdata[8*k +: 8];
        end
    end

    initial begin
        for (k = 0; k < 64; k = k + 1) begin
            imem[k] = 32'h00000013; // NOP (ADDI x0,x0,0)
            dmem[k] = 32'b0;
        end

        // Test program:
        // x1=5; x2=7; x3=x1+x2; MEM[0]=x3; x4=MEM[0];
        // if (x3==x4) skip the x5=99 instruction; x5=42; loop.
        imem[0] = 32'h00500093;
        imem[1] = 32'h00700113;
        imem[2] = 32'h002081b3;
        imem[3] = 32'h00302023;
        imem[4] = 32'h00002203;
        imem[5] = 32'h00418463;
        imem[6] = 32'h06300293;
        imem[7] = 32'h02a00293;
        imem[8] = 32'h0000006f;

        #12 reset = 0;
        cycles = 0;
        while (cycles < 20) begin
            @(posedge clk);
            #1 cycles = cycles + 1;
        end

        if (dut.regs[1] !== 32'd5)  $fatal(1, "FAIL: x1 expected 5");
        if (dut.regs[2] !== 32'd7)  $fatal(1, "FAIL: x2 expected 7");
        if (dut.regs[3] !== 32'd12) $fatal(1, "FAIL: x3 expected 12");
        if (dut.regs[4] !== 32'd12) $fatal(1, "FAIL: x4 expected 12");
        if (dut.regs[5] !== 32'd42) $fatal(1, "FAIL: branch or x5 write failed");
        if (dmem[0] !== 32'd12)     $fatal(1, "FAIL: data memory expected 12");
        if (dut.regs[0] !== 32'd0)  $fatal(1, "FAIL: x0 changed");

        $display("PASS: RV32I core smoke test completed successfully.");
        $display("x1=%0d x2=%0d x3=%0d x4=%0d x5=%0d MEM[0]=%0d",
                 dut.regs[1], dut.regs[2], dut.regs[3],
                 dut.regs[4], dut.regs[5], dmem[0]);
        $finish;
    end

    initial begin
        $dumpfile("riscv_core.vcd");
        $dumpvars(0, tb_riscv_core);
    end
endmodule
