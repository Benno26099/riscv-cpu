module tb_instruction_mem_sync;
    import rv32i_pkg::*;

    logic clk = 1'b0;
    logic rst;
    logic [11:0] word_addr;

    logic [31:0] inst;

    instruction_mem_sync #(.INIT_FILE("tb/tb_instruction_mem.hex")) dut(.*);

    always #5 clk = ~clk;

    task automatic check(input logic rst_in, input logic [11:0] word_addr_in, input logic [31:0] exp);
        rst       = rst_in;
        word_addr = word_addr_in;

        @(posedge clk);
        #1;
        if (inst !== exp)
            $fatal(1, "FAIL: rst=%b word_addr=%h -> inst=%h, expected %h", rst_in, word_addr_in, inst, exp);
    endtask

    task automatic check_hold(input logic [11:0] word_addr_in, input logic [31:0] exp);
        word_addr = word_addr_in;

        #1;
        if (inst !== exp)
            $fatal(1, "FAIL: inst changed without a clock edge: word_addr=%h -> inst=%h, expected %h", word_addr_in, inst, exp);
    endtask

    initial begin
        $dumpfile("build/instruction_mem_sync.fst");
        $dumpvars;

        // 1. Reset loads NOP whatever the address, even with random initial state.
        check(1'b1, 12'h000, NOP);
        check(1'b1, 12'hfff, NOP);

        // 2. First words, each different: catches an off-by-one or byte-indexed read.
        check(1'b0, 12'h000, 32'h0050_0093);
        check(1'b0, 12'h001, 32'h00a0_0113);
        check(1'b0, 12'h002, 32'h0020_81b3);
        check(1'b0, 12'h003, 32'h4020_8233);

        // 3. Clocked: a new address changes nothing until the next edge.
        check_hold(12'h010, 32'h4020_8233);

        // 4. Words loaded at an @ index, including the top word: every address bit matters.
        check(1'b0, 12'h010, 32'hdead_beef);
        check(1'b0, 12'h7ff, 32'h1234_5678);
        check(1'b0, 12'hfff, 32'hcafe_f00d);

        // 5. Unloaded words read 0 (illegal), even with random initial state.
        check(1'b0, 12'h004, 32'h0000_0000);
        check(1'b0, 12'h00f, 32'h0000_0000);
        check(1'b0, 12'h800, 32'h0000_0000);
        check(1'b0, 12'hffe, 32'h0000_0000);

        // 6. Reset while running wins over the read, then reads resume.
        check(1'b1, 12'h7ff, NOP);
        check(1'b0, 12'h7ff, 32'h1234_5678);
        check(1'b0, 12'h000, 32'h0050_0093);

        $display("PASS");
        $finish;
    end
endmodule
