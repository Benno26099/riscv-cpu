module tb_pc_logic;

    localparam logic [31:0] BASE = 32'h8000_0000;   // non-zero so a broken IMEM_BASE shows

    logic clk = 1'b0;
    always #5 clk = ~clk;

    logic rst;
    logic [31:1] alu_res;
    logic [31:0] imm;
    logic branch;
    logic taken;
    logic jal;
    logic jalr;

    logic [31:0] pc_plus4;
    logic [31:0] pc_address;

    pc_logic #(.IMEM_BASE(BASE)) dut(.*);

    /* verilator lint_off UNUSEDSIGNAL */  // alu_in[0] is dropped, as in the core
    task automatic cycle(input string name, input logic rst_in,
                         input logic branch_in, input logic taken_in,
                         input logic jal_in, input logic jalr_in,
                         input logic [31:0] imm_in, input logic [31:0] alu_in,
                         input logic [31:0] exp);
    /* verilator lint_on UNUSEDSIGNAL */
        rst     = rst_in;
        branch  = branch_in;
        taken   = taken_in;
        jal     = jal_in;
        jalr    = jalr_in;
        imm     = imm_in;
        alu_res = alu_in[31:1];

        @(posedge clk);
        #1;
        if (pc_address !== exp)
            $fatal(1, "FAIL: %s: pc_address=%h, expected %h", name, pc_address, exp);
        if (pc_plus4 !== exp + 32'd4)
            $fatal(1, "FAIL: %s: pc_plus4=%h, expected %h", name, pc_plus4, exp + 32'd4);
    endtask

    initial begin
        $dumpfile("build/pc_logic.fst");
        $dumpvars;

        //                                      rst   br    tk    jal   jalr  imm            alu_res        expected PC
        // 1. Reset wins over jal.
        cycle("reset",                         1'b1, 1'b0, 1'b0, 1'b1, 1'b0, 32'h0000_0100, 32'h0,         BASE);
        cycle("reset held",                    1'b1, 1'b0, 1'b0, 1'b1, 1'b0, 32'h0000_0100, 32'h0,         BASE);

        // 2. Sequential.
        cycle("seq 1",                         1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 32'h0,         32'h0,         BASE + 32'h4);
        cycle("seq 2",                         1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 32'h0,         32'h0,         BASE + 32'h8);

        // 3. Branch taken, forwards and backwards.
        cycle("branch taken +16",              1'b0, 1'b1, 1'b1, 1'b0, 1'b0, 32'h0000_0010, 32'h0,         BASE + 32'h18);
        cycle("branch taken -8",               1'b0, 1'b1, 1'b1, 1'b0, 1'b0, 32'hFFFF_FFF8, 32'h0,         BASE + 32'h10);

        // 4. Not taken, and taken without branch: both fall through.
        cycle("branch not taken",              1'b0, 1'b1, 1'b0, 1'b0, 1'b0, 32'h0000_0100, 32'h0,         BASE + 32'h14);
        cycle("taken but not a branch",        1'b0, 1'b0, 1'b1, 1'b0, 1'b0, 32'h0000_0100, 32'h0,         BASE + 32'h18);

        // 5. jal: PC + imm, taken ignored.
        cycle("jal +0x400",                    1'b0, 1'b0, 1'b0, 1'b1, 1'b0, 32'h0000_0400, 32'h0,         BASE + 32'h418);
        cycle("jal back to base, taken=1",     1'b0, 1'b0, 1'b1, 1'b1, 1'b0, 32'hFFFF_FBE8, 32'h0,         BASE);

        // 6. jalr: ALU result with bit 0 cleared, imm ignored.
        cycle("jalr odd target",               1'b0, 1'b0, 1'b0, 1'b0, 1'b1, 32'h0000_0100, 32'h0000_2345, 32'h0000_2344);
        cycle("jalr even target",              1'b0, 1'b0, 1'b0, 1'b0, 1'b1, 32'h0000_0100, 32'h0000_0FF0, 32'h0000_0FF0);

        // 7. PC + 4 wraps past 0xFFFF_FFFC.
        cycle("jalr to top word",              1'b0, 1'b0, 1'b0, 1'b0, 1'b1, 32'h0,         32'hFFFF_FFFD, 32'hFFFF_FFFC);
        cycle("seq wraps to 0",                1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 32'h0,         32'h0,         32'h0000_0000);

        // 8. Reset mid-run.
        cycle("seq",                           1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 32'h0,         32'h0,         32'h0000_0004);
        cycle("reset mid-run",                 1'b1, 1'b0, 1'b0, 1'b0, 1'b0, 32'h0,         32'h0,         BASE);
        cycle("run after reset",               1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 32'h0,         32'h0,         BASE + 32'h4);

        $display("PASS");
        $finish;
    end

endmodule
