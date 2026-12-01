module tb_lsu;
    import rv32i_pkg::*;

    localparam int DMEM_BYTES = 16384;
    localparam int NUM_WORDS  = DMEM_BYTES / 4;
    localparam int ADDR_W     = $clog2(NUM_WORDS);
    localparam logic [ADDR_W-1:0] TOP_WORD = ADDR_W'(NUM_WORDS - 1);   // highest word address

    logic clk = 1'b0;
    logic [ADDR_W-1:0] word_addr;
    logic [1:0] byte_off;
    logic [31:0] rs2_data;
    logic [1:0] funct3;     // funct3[1:0] only: store size
    logic mem_we = 1'b0;    // low from time 0, so no stray write on the first edge

    logic [31:0] lsu_data;

    lsu #(.DMEM_BYTES(DMEM_BYTES)) dut(.*);

    always #5 clk = ~clk;

    // Store sizes: the LSU only sees funct3[1:0], so slice the package constants.
    localparam logic [1:0] SB = F3_SB[1:0];
    localparam logic [1:0] SH = F3_SH[1:0];
    localparam logic [1:0] SW = F3_SW[1:0];

    // Drive one store, let it land on the next rising edge, then drop mem_we.
    task automatic store(input logic [ADDR_W-1:0] addr_in, input logic [1:0] off_in,
                         input logic [31:0] data_in, input logic [1:0] size_in);
        word_addr = addr_in;
        byte_off  = off_in;
        rs2_data  = data_in;
        funct3    = size_in;
        mem_we    = 1'b1;
        @(posedge clk);
        #1;
        mem_we    = 1'b0;
    endtask

    // Read is combinational: set the address, settle, compare. No clock needed.
    task automatic check_read(input logic [ADDR_W-1:0] addr_in, input logic [31:0] exp);
        word_addr = addr_in;
        #1;
        if (lsu_data !== exp)
            $fatal(1, "FAIL: word_addr=%0d -> lsu_data=%h, expected %h",
                   addr_in, lsu_data, exp);
    endtask

    initial begin
        $dumpfile("build/lsu.fst");
        $dumpvars;

        // Test 1: sw then read returns the whole word.
        store(5, 2'b00, 32'h1122_3344, SW);
        check_read(5, 32'h1122_3344);

        // Test 2: sb at every offset writes only that lane. rs2's upper bytes
        // are junk (0x123456__): only the low byte may reach memory.
        store(5, 2'b00, 32'h1234_56AA, SB);
        check_read(5, 32'h1122_33AA);
        store(5, 2'b01, 32'h1234_56BB, SB);
        check_read(5, 32'h1122_BBAA);
        store(5, 2'b10, 32'h1234_56CC, SB);
        check_read(5, 32'h11CC_BBAA);
        store(5, 2'b11, 32'h1234_56DD, SB);
        check_read(5, 32'hDDCC_BBAA);

        // Test 3: sh at both aligned offsets writes only that half.
        // Upper half of rs2 is junk (0xABCD____): only rs2[15:0] may reach memory.
        store(6, 2'b00, 32'h1122_3344, SW);
        store(6, 2'b00, 32'hABCD_5566, SH);
        check_read(6, 32'h1122_5566);
        store(6, 2'b10, 32'hABCD_7788, SH);
        check_read(6, 32'h7788_5566);

        // Test 4: mem_we = 0 blocks the write, even with a valid store size.
        word_addr = 5;
        byte_off  = 2'b00;
        rs2_data  = 32'hBAD0_BAD0;
        funct3    = SW;
        mem_we    = 1'b0;
        @(posedge clk);
        #1;
        check_read(5, 32'hDDCC_BBAA);

        // Test 5: funct3[1:0] = 11 is not a store: no lanes written, even with mem_we = 1.
        store(5, 2'b00, 32'hBAD1_BAD1, 2'b11);
        check_read(5, 32'hDDCC_BBAA);

        // Test 6: the write lands on the clock edge, not before; the read follows it at once.
        word_addr = 6;
        byte_off  = 2'b00;
        rs2_data  = 32'hCAFE_F00D;
        funct3    = SW;
        mem_we    = 1'b1;
        #1;
        if (lsu_data !== 32'h7788_5566)
            $fatal(1, "FAIL: write visible before clock edge: %h", lsu_data);
        @(posedge clk);
        #1;
        mem_we    = 1'b0;
        check_read(6, 32'hCAFE_F00D);

        // Test 7: address boundaries, and words don't interfere with each other.
        store(0,             2'b00, 32'h0000_AAAA, SW);
        store(TOP_WORD,      2'b00, 32'hFFFF_BBBB, SW);
        check_read(0,             32'h0000_AAAA);
        check_read(TOP_WORD,      32'hFFFF_BBBB);
        check_read(5,             32'hDDCC_BBAA);
        check_read(6,             32'hCAFE_F00D);

        $display("PASS");
        $finish;
    end

endmodule
