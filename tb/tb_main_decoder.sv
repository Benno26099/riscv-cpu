module tb_main_decoder;
    import rv32i_pkg::*;

    logic [31:0] inst;

    logic reg_we;
    logic mem_we;
    logic branch;
    logic jal;
    logic jalr;
    logic halt;
    sel_a_t sel_a;
    sel_b_t sel_b;
    wb_sel_t wb_sel;
    imm_sel_t imm_sel;
    alu_type_t alu_type;
    logic illegal;

    main_decoder dut(.*);

    typedef struct packed {
        logic       reg_we;
        logic       mem_we;
        logic       branch;
        logic       jal;
        logic       jalr;
        logic       halt;
        logic       illegal;
        logic [1:0] sel_a;
        logic       sel_b;
        logic [1:0] wb_sel;
        logic [2:0] imm_sel;
        logic [1:0] alu_type;
    } ctrl_t;

    localparam ctrl_t CARE_ALL    = '1;
    localparam ctrl_t CARE_NO_IMM = '{imm_sel: 3'b000, default: '1};
    localparam ctrl_t CARE_NO_WB  = '{wb_sel: 2'b00, default: '1};
    localparam ctrl_t CARE_JAL    = '{sel_a: 2'b00, sel_b: 1'b0, alu_type: 2'b00,
                                      default: '1};
    localparam ctrl_t CARE_BRANCH = '{sel_a: 2'b00, sel_b: 1'b0, alu_type: 2'b00,
                                      wb_sel: 2'b00, default: '1};
    localparam ctrl_t CARE_EN     = '{sel_a: 2'b00, sel_b: 1'b0, alu_type: 2'b00,
                                      wb_sel: 2'b00, imm_sel: 3'b000, default: '1};

    localparam ctrl_t EXP_R      = '{reg_we: 1'b1, sel_a: SEL_A_RS1, sel_b: SEL_B_RS2,
                                     wb_sel: WB_ALU, alu_type: TYPE_R, default: '0};
    localparam ctrl_t EXP_I      = '{reg_we: 1'b1, sel_a: SEL_A_RS1, sel_b: SEL_B_IMM,
                                     wb_sel: WB_ALU, imm_sel: IMM_I, alu_type: TYPE_I, default: '0};
    localparam ctrl_t EXP_LOAD   = '{reg_we: 1'b1, sel_a: SEL_A_RS1, sel_b: SEL_B_IMM,
                                     wb_sel: WB_LOAD, imm_sel: IMM_I, alu_type: TYPE_ADD, default: '0};
    localparam ctrl_t EXP_STORE  = '{mem_we: 1'b1, sel_a: SEL_A_RS1, sel_b: SEL_B_IMM,
                                     imm_sel: IMM_S, alu_type: TYPE_ADD, default: '0};
    localparam ctrl_t EXP_BRANCH = '{branch: 1'b1, imm_sel: IMM_B, default: '0};
    localparam ctrl_t EXP_LUI    = '{reg_we: 1'b1, sel_a: SEL_A_ZERO, sel_b: SEL_B_IMM,
                                     wb_sel: WB_ALU, imm_sel: IMM_U, alu_type: TYPE_ADD, default: '0};
    localparam ctrl_t EXP_AUIPC  = '{reg_we: 1'b1, sel_a: SEL_A_PC, sel_b: SEL_B_IMM,
                                     wb_sel: WB_ALU, imm_sel: IMM_U, alu_type: TYPE_ADD, default: '0};
    localparam ctrl_t EXP_JAL    = '{reg_we: 1'b1, jal: 1'b1, wb_sel: WB_PC4, imm_sel: IMM_J,
                                     default: '0};
    localparam ctrl_t EXP_JALR   = '{reg_we: 1'b1, jalr: 1'b1, sel_a: SEL_A_RS1, sel_b: SEL_B_IMM,
                                     wb_sel: WB_PC4, imm_sel: IMM_I, alu_type: TYPE_ADD, default: '0};
    localparam ctrl_t EXP_NOP    = '0;
    localparam ctrl_t EXP_HALT   = '{halt: 1'b1, default: '0};
    localparam ctrl_t EXP_ILL    = '{illegal: 1'b1, default: '0};

    int checks = 0;

    task automatic check(input string name, input logic [31:0] inst_in,
                         input ctrl_t exp, input ctrl_t care);
        ctrl_t got;

        sel_a_t    exp_sel_a    = sel_a_t'(exp.sel_a);
        sel_b_t    exp_sel_b    = sel_b_t'(exp.sel_b);
        wb_sel_t   exp_wb_sel   = wb_sel_t'(exp.wb_sel);
        imm_sel_t  exp_imm_sel  = imm_sel_t'(exp.imm_sel);
        alu_type_t exp_alu_type = alu_type_t'(exp.alu_type);

        inst = inst_in;
        #1;
        got = '{reg_we: reg_we, mem_we: mem_we, branch: branch, jal: jal, jalr: jalr,
                halt: halt, illegal: illegal, sel_a: sel_a, sel_b: sel_b, wb_sel: wb_sel,
                imm_sel: imm_sel, alu_type: alu_type};
        checks++;


        if (halt && illegal)
            $fatal(1, "FAIL: %s (%h): halt and illegal both 1", name, inst_in);

        if (((got ^ exp) & care) != '0)
            $fatal(1, "FAIL: %s (%h)\n  got: we=%b mem_we=%b br=%b jal=%b jalr=%b halt=%b ill=%b sel_a=%s sel_b=%s wb=%s imm=%s type=%s\n  exp: we=%b mem_we=%b br=%b jal=%b jalr=%b halt=%b ill=%b sel_a=%s sel_b=%s wb=%s imm=%s type=%s\n  care mask: %b",
                   name, inst_in,
                   got.reg_we, got.mem_we, got.branch, got.jal, got.jalr, got.halt, got.illegal,
                   sel_a.name(), sel_b.name(), wb_sel.name(), imm_sel.name(), alu_type.name(),
                   exp.reg_we, exp.mem_we, exp.branch, exp.jal, exp.jalr, exp.halt, exp.illegal,
                   exp_sel_a.name(), exp_sel_b.name(), exp_wb_sel.name(),
                   exp_imm_sel.name(), exp_alu_type.name(),
                   care);
    endtask

    initial begin
        $dumpfile("build/main_decoder.fst");
        $dumpvars;

        // Vectors assembled from sw/tests/decoder_vectors.S (see the commands at its top).
        // Register fields are non-zero throughout: rd = x3/x1, rs1 = x1/x2, rs2 = x2.

        // 1. OP (R-type): every instruction, since funct7 legality depends on funct3.
        check("add",   32'h002081b3, EXP_R, CARE_NO_IMM);
        check("sub",   32'h402081b3, EXP_R, CARE_NO_IMM);
        check("sll",   32'h002091b3, EXP_R, CARE_NO_IMM);
        check("slt",   32'h0020a1b3, EXP_R, CARE_NO_IMM);
        check("sltu",  32'h0020b1b3, EXP_R, CARE_NO_IMM);
        check("xor",   32'h0020c1b3, EXP_R, CARE_NO_IMM);
        check("srl",   32'h0020d1b3, EXP_R, CARE_NO_IMM);
        check("sra",   32'h4020d1b3, EXP_R, CARE_NO_IMM);
        check("or",    32'h0020e1b3, EXP_R, CARE_NO_IMM);
        check("and",   32'h0020f1b3, EXP_R, CARE_NO_IMM);

        // 2. OP-IMM. addi/andi have inst[31:25] full of immediate bits: they must NOT be
        //    funct7-checked. Shifts must be.
        check("addi -5",     32'hffb08193, EXP_I, CARE_ALL);
        check("slti -5",     32'hffb0a193, EXP_I, CARE_ALL);
        check("sltiu -5",    32'hffb0b193, EXP_I, CARE_ALL);
        check("xori -5",     32'hffb0c193, EXP_I, CARE_ALL);
        check("ori -5",      32'hffb0e193, EXP_I, CARE_ALL);
        check("andi -1",     32'hfff0f193, EXP_I, CARE_ALL);
        check("slli 31",     32'h01f09193, EXP_I, CARE_ALL);
        check("srli 31",     32'h01f0d193, EXP_I, CARE_ALL);
        check("srai 31",     32'h41f0d193, EXP_I, CARE_ALL);

        // 3. BRANCH: all six legal funct3 values.
        check("beq",   32'h00208463, EXP_BRANCH, CARE_BRANCH);
        check("bne",   32'h00209463, EXP_BRANCH, CARE_BRANCH);
        check("blt",   32'h0020c463, EXP_BRANCH, CARE_BRANCH);
        check("bge",   32'h0020d463, EXP_BRANCH, CARE_BRANCH);
        check("bltu",  32'h0020e463, EXP_BRANCH, CARE_BRANCH);
        check("bgeu",  32'h0020f463, EXP_BRANCH, CARE_BRANCH);

        // 4. LOAD / STORE: every legal size.
        check("lb",    32'hffc08183, EXP_LOAD, CARE_ALL);
        check("lh",    32'hffc09183, EXP_LOAD, CARE_ALL);
        check("lw",    32'hffc0a183, EXP_LOAD, CARE_ALL);
        check("lbu",   32'hffc0c183, EXP_LOAD, CARE_ALL);
        check("lhu",   32'hffc0d183, EXP_LOAD, CARE_ALL);
        check("sb",    32'hfe208e23, EXP_STORE, CARE_NO_WB);
        check("sh",    32'hfe209e23, EXP_STORE, CARE_NO_WB);
        check("sw",    32'hfe20ae23, EXP_STORE, CARE_NO_WB);

        // 5. U / J types.
        check("lui",   32'hfffff1b7, EXP_LUI,   CARE_ALL);
        check("auipc", 32'h12345197, EXP_AUIPC, CARE_ALL);
        check("jal",   32'h001000ef, EXP_JAL,   CARE_JAL);
        check("jalr",  32'hffc100e7, EXP_JALR,  CARE_ALL);

        // 6. fence (incl. non-zero rd/rs1, which the spec says to ignore) and ecall/ebreak.
        check("fence",             32'h0ff0000f, EXP_NOP,  CARE_EN);
        check("fence rd=x1 rs1=x2", 32'h0ff1008f, EXP_NOP,  CARE_EN);
        check("ecall",             32'h00000073, EXP_HALT, CARE_EN);
        check("ebreak",            32'h00100073, EXP_HALT, CARE_EN);

        // 7. Illegal: unknown opcodes (the default arm).
        check("all zeros",         32'h00000000, EXP_ILL, CARE_EN);
        check("all ones",          32'hffffffff, EXP_ILL, CARE_EN);
        check("compressed",        32'h00010001, EXP_ILL, CARE_EN);

        // 8. Illegal: reserved encodings inside valid opcodes. Each arm sets an enable
        //    before its legality check fails, so these also prove the final override works.
        check("mul",               32'h022081b3, EXP_ILL, CARE_EN);
        check("sll funct7=0100000", 32'h402091b3, EXP_ILL, CARE_EN);
        check("xor funct7=0100000", 32'h4020c1b3, EXP_ILL, CARE_EN);
        check("slli inst[30]=1",   32'h40009193, EXP_ILL, CARE_EN);
        check("slli inst[25]=1",   32'h02009193, EXP_ILL, CARE_EN);
        check("srli inst[25]=1",   32'h0200d193, EXP_ILL, CARE_EN);
        check("srai inst[25]=1",   32'h4200d193, EXP_ILL, CARE_EN);
        check("jalr funct3=001",   32'hffc110e7, EXP_ILL, CARE_EN);
        check("branch funct3=010", 32'h0020a463, EXP_ILL, CARE_EN);
        check("branch funct3=011", 32'h0020b463, EXP_ILL, CARE_EN);
        check("load funct3=011",   32'hffc0b183, EXP_ILL, CARE_EN);
        check("load funct3=110",   32'hffc0e183, EXP_ILL, CARE_EN);
        check("load funct3=111",   32'hffc0f183, EXP_ILL, CARE_EN);
        check("store funct3=011",  32'hfe20be23, EXP_ILL, CARE_EN);
        check("store funct3=100",  32'hfe20ce23, EXP_ILL, CARE_EN);
        check("fence.i",           32'h0000100f, EXP_ILL, CARE_EN);

        // 9. Illegal SYSTEM encodings: none of these may halt.
        check("csrrw",             32'h340091f3, EXP_ILL, CARE_EN);
        check("csrr mhartid",      32'hf14021f3, EXP_ILL, CARE_EN);
        check("csrrwi",            32'h3402d1f3, EXP_ILL, CARE_EN);
        check("mret",              32'h30200073, EXP_ILL, CARE_EN);
        check("wfi",               32'h10500073, EXP_ILL, CARE_EN);
        check("ecall rd=x1",       32'h000000f3, EXP_ILL, CARE_EN);
        check("ebreak rs1=x1",     32'h00108073, EXP_ILL, CARE_EN);
        check("SYSTEM imm=2",      32'h00200073, EXP_ILL, CARE_EN);

        $display("PASS (%0d checks)", checks);
        $finish;
    end

endmodule
