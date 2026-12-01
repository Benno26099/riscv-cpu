`default_nettype none

module load_extend
    import rv32i_pkg::*;
    (
        input logic [1:0] alu_res,
        input logic [31:0] lsu_data,
        input logic [2:0] funct3,

        output logic [31:0] ld_extend
    );

    logic [7:0] ld_byte;
    logic [15:0] ld_half;

    assign ld_byte = lsu_data[alu_res*8 +: 8];
    assign ld_half = lsu_data[alu_res[1]*16 +: 16];

    always_comb begin

        case (funct3)
            F3_LB:
                ld_extend = {{24{ld_byte[7]}}, ld_byte};
            F3_LH:
                ld_extend = {{16{ld_half[15]}}, ld_half};
            F3_LW:
                ld_extend = lsu_data;
            F3_LBU:
                ld_extend = {24'b0, ld_byte};
            F3_LHU:
                ld_extend = {16'b0, ld_half};
            default:
                ld_extend = 32'b0;
        endcase
    end

endmodule

`default_nettype wire
