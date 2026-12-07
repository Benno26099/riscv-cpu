`default_nettype none

module lsu
    import rv32i_pkg::*;
    #(
        parameter  int    DMEM_BYTES = 16384,
        parameter  string INIT_FILE  = "",
        localparam int    NUM_WORDS  = DMEM_BYTES / 4,
        localparam int    ADDR_W     = $clog2(NUM_WORDS)
    ) (
        input logic clk,
        input logic [ADDR_W-1:0] word_addr,
        input logic [1:0] byte_off,
        input logic [31:0] rs2_data,
        input logic [1:0] funct3,       // funct3[1:0] only: store size
        input logic mem_we,

        output logic [31:0] lsu_data
    );

    logic [31:0] mem [NUM_WORDS];

    initial begin
`ifdef SYNTHESIS
        if (INIT_FILE != "")
            $readmemh(INIT_FILE, mem);
`else
        string file = INIT_FILE;
        void'($value$plusargs("DMEM=%s", file));    // +DMEM=<path> overrides INIT_FILE
        foreach (mem[i])
            mem[i] = 32'h0000_0000;
        if (file != "")
            $readmemh(file, mem);
`endif
    end

    logic [3:0] be_base;
    logic [3:0] byte_en;

    always_comb begin : byte_enables

        case(funct3)
            2'b00:   be_base = 4'b0001;
            2'b01:   be_base = 4'b0011;
            2'b10:   be_base = 4'b1111;
            default: be_base = 4'b0000;
        endcase

    end

    assign byte_en = (be_base << byte_off) & {4{mem_we}};

    logic [31:0] wdata;

    always_comb begin : store_data

        case(funct3)
            2'b00:   wdata = {4{rs2_data[7:0]}};
            2'b01:   wdata = {2{rs2_data[15:0]}};
            2'b10:   wdata = rs2_data[31:0];
            default: wdata = rs2_data;
        endcase

    end

    always_ff @(posedge clk) begin
        for (int i = 0; i < 4; i++) begin
            if (byte_en[i])
                mem[word_addr][8*i +: 8] <= wdata[8*i +: 8];
        end
    end

    assign lsu_data = mem[word_addr];

endmodule

`default_nettype wire
