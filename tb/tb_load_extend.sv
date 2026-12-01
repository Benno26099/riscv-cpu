module tb_load_extend;
    import rv32i_pkg::*;

    logic [1:0] alu_res;
    logic [31:0] lsu_data;
    logic [2:0] funct3;

    logic [31:0] ld_extend;

    load_extend dut(.*);

    task automatic check(input logic [1:0] alu_res_in, input logic [31:0] lsu_data_in,
                         input logic [2:0] funct3_in, input logic [31:0] expected);

        alu_res = alu_res_in;
        lsu_data = lsu_data_in;
        funct3 = funct3_in;

        #1;
        if (ld_extend !== expected)
            $fatal(1, "FAIL: alu_res=%b lsu_data=%h funct3=%b -> ld_extend=%h, expected %h",
                   alu_res_in, lsu_data_in, funct3_in, ld_extend, expected);

    endtask

    // Test word: every byte different, with a mix of sign bits set and clear.
    //   offset:  11   10   01   00
    //   byte:    80   7F   FF   01
    localparam logic [31:0] WORD = 32'h807F_FF01;

    initial begin
        $dumpfile("build/load_extend.fst");
        $dumpvars;

        // lb / lbu at every offset: proves byte select, and that only the
        // signed form copies bit 7 upward (differs at offsets 01 and 11).
        check(2'b00, WORD, F3_LB,  32'h0000_0001);
        check(2'b00, WORD, F3_LBU, 32'h0000_0001);
        check(2'b01, WORD, F3_LB,  32'hFFFF_FFFF);
        check(2'b01, WORD, F3_LBU, 32'h0000_00FF);
        check(2'b10, WORD, F3_LB,  32'h0000_007F);
        check(2'b10, WORD, F3_LBU, 32'h0000_007F);
        check(2'b11, WORD, F3_LB,  32'hFFFF_FF80);
        check(2'b11, WORD, F3_LBU, 32'h0000_0080);

        // lh / lhu at both aligned offsets. The sign bit is bit 15 of the
        // halfword: 0xFF01 has bit 7 = 0 but bit 15 = 1, so taking the
        // byte's sign bit by mistake gives the wrong answer here.
        check(2'b00, WORD, F3_LH,  32'hFFFF_FF01);
        check(2'b00, WORD, F3_LHU, 32'h0000_FF01);
        check(2'b10, WORD, F3_LH,  32'hFFFF_807F);
        check(2'b10, WORD, F3_LHU, 32'h0000_807F);

        // lw: whole word, unchanged.
        check(2'b00, WORD, F3_LW,  WORD);

        // Non-load funct3 values: default arm gives 0.
        check(2'b00, WORD, 3'b011, 32'h0000_0000);
        check(2'b00, WORD, 3'b110, 32'h0000_0000);
        check(2'b00, WORD, 3'b111, 32'h0000_0000);

        $display("PASS");
        $finish;
    end

endmodule
