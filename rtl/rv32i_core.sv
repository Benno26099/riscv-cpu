`default_nettype none

module rv32i_core
    import rv32i_pkg::*;
    #(
        parameter  logic [31:0] IMEM_BASE      = 32'h0,
        parameter  string       IMEM_INIT_FILE = "",
        parameter  int          IMEM_BYTES     = 16384,
        parameter  string       DMEM_INIT_FILE = "",
        parameter  int          DMEM_BYTES     = 16384,
        localparam int          IMEM_ADDR_W    = $clog2(IMEM_BYTES / 4),
        localparam int          DMEM_ADDR_W    = $clog2(DMEM_BYTES / 4)
    )
    (
        input logic clk,
        input logic rst,

        output logic halt,
        output logic illegal
    );


    logic [31:0] pc_address;
    logic [31:0] inst;
    logic [31:0] imm;
    logic [31:0] rs1_data;
    logic [31:0] rs2_data;
    logic [31:0] alu_res;
    logic branch;
    logic taken;
    logic jal;
    logic jalr;

    logic [31:0] pc_plus4;

    pc_logic #(.IMEM_BASE(IMEM_BASE)) u_pc_logic (
        .clk        (clk),
        .rst        (rst),
        .alu_res    (alu_res[31:1]),
        .imm        (imm),
        .branch     (branch),
        .taken      (taken),
        .jal        (jal),
        .jalr       (jalr),
        .pc_plus4   (pc_plus4),
        .pc_address (pc_address)
    );

    instruction_mem #(
        .IMEM_BYTES (IMEM_BYTES),
        .INIT_FILE  (IMEM_INIT_FILE)
    ) u_instruction_mem (
        .word_addr  (pc_address[IMEM_ADDR_W+1:2]),
        .inst       (inst)
    );

    logic reg_we;
    logic [31:0] wb_data;
    imm_sel_t imm_sel;
    logic mem_we;
    sel_a_t sel_a;
    sel_b_t sel_b;
    wb_sel_t wb_sel;
    alu_type_t alu_type;

    main_decoder u_main_decoder (
        .inst       (inst),
        .reg_we     (reg_we),
        .mem_we     (mem_we),
        .branch     (branch),
        .jal        (jal),
        .jalr       (jalr),
        .halt       (halt),
        .sel_a      (sel_a),
        .sel_b      (sel_b),
        .wb_sel     (wb_sel),
        .imm_sel    (imm_sel),
        .alu_type   (alu_type),
        .illegal    (illegal)
    );

    register_file u_register_file (
        .clk        (clk),
        .rs1        (inst[19:15]),
        .rs2        (inst[24:20]),
        .reg_we     (reg_we),
        .rd         (inst[11:7]),
        .wb_data    (wb_data),
        .rs1_data   (rs1_data),
        .rs2_data   (rs2_data)
    );

    imm_gen u_imm_gen (
        .inst       (inst[31:7]),
        .imm_sel    (imm_sel),
        .imm_data   (imm)
    );

    branch_comp u_branch_comp (
        .rs1_data   (rs1_data),
        .rs2_data   (rs2_data),
        .funct3     (inst[14:12]),
        .taken      (taken)
    );

    alu_op_t alu_op;

    alu_control u_alu_control (
        .inst30     (inst[30]),
        .funct3     (inst[14:12]),
        .alu_type   (alu_type),
        .alu_op     (alu_op)
    );

    logic [31:0] alu_a_in;
    logic [31:0] alu_b_in;

    always_comb begin : alu_a_mux

        case(sel_a)
            SEL_A_RS1:  alu_a_in = rs1_data;
            SEL_A_PC:   alu_a_in = pc_address;
            SEL_A_ZERO: alu_a_in = 32'h0;
            default:    alu_a_in = rs1_data;
        endcase

    end

    always_comb begin : alu_b_mux

        case(sel_b)
            SEL_B_RS2:  alu_b_in = rs2_data;
            SEL_B_IMM:  alu_b_in = imm;
            default:    alu_b_in = rs2_data;
        endcase

    end

    alu u_alu (
        .a          (alu_a_in),
        .b          (alu_b_in),
        .alu_op     (alu_op),
        .alu_res    (alu_res)
    );

    logic [31:0] lsu_data;
    logic [31:0] ld_extend;

    lsu #(
        .DMEM_BYTES (DMEM_BYTES),
        .INIT_FILE  (DMEM_INIT_FILE)
    ) u_lsu (
        .clk        (clk),
        .word_addr  (alu_res[DMEM_ADDR_W+1:2]),
        .byte_off   (alu_res[1:0]),
        .rs2_data   (rs2_data),
        .funct3     (inst[13:12]),
        .mem_we     (mem_we),
        .lsu_data   (lsu_data)
    );

    load_extend u_load_extend (
        .alu_res    (alu_res[1:0]),
        .lsu_data   (lsu_data),
        .funct3     (inst[14:12]),
        .ld_extend  (ld_extend)
    );

    always_comb begin : wb_mux

        case(wb_sel)
            WB_ALU:     wb_data = alu_res;
            WB_LOAD:    wb_data = ld_extend;
            WB_PC4:     wb_data = pc_plus4;
            default:    wb_data = alu_res;
        endcase

    end


endmodule

`default_nettype wire
