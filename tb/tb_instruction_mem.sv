module tb_instruction_mem;

    logic [11:0] word_addr;

    logic [31:0] inst;

    instruction_mem #(.INIT_FILE("tb/tb_instruction_mem.hex")) dut(.*);

    task automatic check(input logic [11:0] word_addr_in, input logic [31:0] exp);
        word_addr = word_addr_in;

        #1;
        if (inst !== exp)
            $fatal(1, "FAIL: word_addr=%h -> inst=%h, expected %h", word_addr_in, inst, exp);
    endtask

    initial begin
        $dumpfile("build/instruction_mem.fst");
        $dumpvars;

        // 1. First words, each different: catches an off-by-one or byte-indexed read.
        check(12'h000, 32'h0050_0093);
        check(12'h001, 32'h00a0_0113);
        check(12'h002, 32'h0020_81b3);
        check(12'h003, 32'h4020_8233);

        // 2. Words loaded at an @ index, including the top word: every address bit matters.
        check(12'h010, 32'hdead_beef);
        check(12'h7ff, 32'h1234_5678);
        check(12'hfff, 32'hcafe_f00d);

        // 3. Unloaded words read 0 (illegal), even with random initial state.
        check(12'h004, 32'h0000_0000);
        check(12'h00f, 32'h0000_0000);
        check(12'h800, 32'h0000_0000);
        check(12'hffe, 32'h0000_0000);

        // 4. Combinational: reading again gives the same word, no state.
        check(12'h000, 32'h0050_0093);

        $display("PASS");
        $finish;
    end

endmodule
