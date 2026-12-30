module instruction_mem_sync
    import rv32i_pkg::*;
    #(
        parameter  int    IMEM_BYTES = 16384,
        parameter  string INIT_FILE  = "",
        localparam int    NUM_WORDS  = IMEM_BYTES / 4,
        localparam int    ADDR_W     = $clog2(NUM_WORDS)
    )(
        input logic clk,
        input logic rst,
        input logic [ADDR_W-1:0] word_addr,
        output logic [31:0] inst
    );

    logic [31:0] mem [NUM_WORDS];

    initial begin
`ifdef SYNTHESIS
        if (INIT_FILE != "")
            $readmemh(INIT_FILE, mem);
`else
        string file = INIT_FILE;
        void'($value$plusargs("IMEM=%s", file));    // +IMEM=<path> overrides INIT_FILE
        foreach (mem[i])
            mem[i] = 32'h0000_0000;                 // unloaded words decode as illegal
        if (file != "")
            $readmemh(file, mem);
`endif
    end

    always_ff @(posedge clk) begin
        if (rst) begin
            inst <= NOP;
        end else begin
            inst <= mem[word_addr];
        end
    end


endmodule
