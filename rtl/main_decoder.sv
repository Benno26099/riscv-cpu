`default_nettype none

module main_decoder
    import rv32i_pkg::*;
    (
        input logic [31:0] inst,

        output logic reg_we,
        output logic mem_we,
        output logic branch,
        output logic jal,
        output logic jalr,
        output logic halt,

        output sel_a_t sel_a,
        output sel_b_t sel_b,
        output wb_sel_t wb_sel,
        output imm_sel_t imm_sel,
        output alu_type_t alu_type,
        output logic illegal
    );

    logic [6:0] opcode;
    logic [2:0] funct3;
    logic [6:0] funct7;

    assign opcode = inst[6:0];
    assign funct3 = inst[14:12];
    assign funct7 = inst[31:25];

    always_comb begin

        reg_we   = 1'b0;
        mem_we   = 1'b0;
        branch   = 1'b0;
        jal      = 1'b0;
        jalr     = 1'b0;
        halt     = 1'b0;

        sel_a    = SEL_A_RS1;
        sel_b    = SEL_B_RS2;
        wb_sel   = WB_ALU;
        imm_sel  = IMM_I;
        alu_type = TYPE_ADD;
        illegal  = 1'b1;

        case (opcode)
            OPCODE_LUI: begin
                illegal = 1'b0;
                reg_we  = 1'b1;
                sel_a   = SEL_A_ZERO;
                sel_b   = SEL_B_IMM;
                imm_sel = IMM_U;
            end
            OPCODE_AUIPC: begin
                illegal = 1'b0;
                reg_we  = 1'b1;
                sel_a   = SEL_A_PC;
                sel_b   = SEL_B_IMM;
                imm_sel = IMM_U;
            end
            OPCODE_JAL: begin
                illegal = 1'b0;
                reg_we  = 1'b1;
                jal     = 1'b1;
                imm_sel = IMM_J;
                wb_sel  = WB_PC4;
            end
            OPCODE_JALR: begin
                if (funct3 == 3'b000)
                    illegal = 1'b0;
                reg_we  = 1'b1;
                jalr    = 1'b1;
                sel_b   = SEL_B_IMM;
                wb_sel  = WB_PC4;
            end
            OPCODE_BRANCH: begin
                if (funct3 inside {F3_BEQ, F3_BNE, F3_BLT, F3_BGE, F3_BLTU, F3_BGEU})
                    illegal = 1'b0;
                branch  = 1'b1;
                imm_sel = IMM_B;
            end
            OPCODE_LOAD: begin
                if (funct3 inside {F3_LB, F3_LH, F3_LW, F3_LBU, F3_LHU})
                    illegal = 1'b0;
                reg_we  = 1'b1;
                sel_b   = SEL_B_IMM;
                wb_sel  = WB_LOAD;
            end
            OPCODE_STORE: begin
                if (funct3 inside {F3_SB, F3_SH, F3_SW})
                    illegal = 1'b0;
                mem_we  = 1'b1;
                sel_b   = SEL_B_IMM;
                imm_sel = IMM_S;
            end
            OPCODE_IMM: begin
                case (funct3)
                    3'b001:  illegal = (funct7 != 7'b0000000);
                    3'b101:  illegal = !(funct7 inside {7'b0000000, 7'b0100000});
                    default: illegal = 1'b0;
                endcase
                reg_we   = 1'b1;
                sel_b    = SEL_B_IMM;
                alu_type = TYPE_I;
            end
            OPCODE_ALU: begin
                if (funct7 == 7'b0000000 ||
                    (funct7 == 7'b0100000 && (funct3 == 3'b000 || funct3 == 3'b101)))
                    illegal = 1'b0;
                reg_we   = 1'b1;
                alu_type = TYPE_R;
            end
            OPCODE_FENCE: begin
                if (funct3 == 3'b000)
                    illegal = 1'b0;
            end
            OPCODE_SYSTEM: begin
                if (inst[31:7] == 25'h0000000 || inst[31:7] == 25'h0002000) begin
                    illegal = 1'b0;
                    halt    = 1'b1;
                end
            end
            default: ;
        endcase
        if (illegal) begin
            reg_we = 1'b0;
            mem_we = 1'b0;
            branch = 1'b0;
            jal    = 1'b0;
            jalr   = 1'b0;
            halt   = 1'b0;
        end

    end

endmodule

`default_nettype wire
