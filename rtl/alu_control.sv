`default_nettype none

module alu_control
    import rv32i_pkg::*;
    (
        input logic inst30,
        input logic [2:0] funct3,
        input alu_type_t alu_type,

        output alu_op_t alu_op
    );

    always_comb begin
        case (alu_type)
            TYPE_ADD: alu_op = ALU_ADD;
            TYPE_R:   alu_op = alu_op_t'({inst30, funct3});
            TYPE_I:   alu_op = alu_op_t'({inst30 & (funct3 == 3'b101), funct3});
            default:  alu_op = ALU_ADD;
        endcase
    end

endmodule

`default_nettype wire
