`default_nettype none

module pc_logic
    #(
        parameter logic [31:0] IMEM_BASE = 32'h0
    )
    (
        input logic clk,
        input logic rst,
        input logic [31:1] alu_res,
        input logic [31:0] imm,
        input logic branch,
        input logic taken,
        input logic jal,
        input logic jalr,

        output logic [31:0] pc_plus4,
        output logic [31:0] pc_address
    );

    logic [31:0] branch_target;
    logic [1:0] pc_sel;
    always_comb begin : adders

        pc_plus4 = pc_address + 32'd4;
        pc_sel[0] = (branch & taken) | jal;
        pc_sel[1] = jalr;
        branch_target = imm + pc_address;

    end

    logic [31:0] pc_next;

    always_comb begin : pc_add_mux

        case(pc_sel)
            2'b00:
                pc_next =  pc_plus4;
            2'b01:
                pc_next = branch_target;
            2'b10:
                pc_next = {alu_res[31:1], 1'b0};
            default: pc_next = pc_plus4;

        endcase

    end

    always_ff @(posedge clk) begin
        if (rst) begin
            pc_address <= IMEM_BASE;
        end
        else begin
            pc_address <= pc_next;
        end
    end
endmodule

`default_nettype wire
