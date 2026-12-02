module tb_alu_control;
    import rv32i_pkg::*;

    logic inst30;
    logic [2:0] funct3;
    alu_type_t alu_type;

    alu_op_t alu_op;

    alu_control dut(.*);

    int checks = 0;

    task automatic check(input alu_type_t alu_type_in, input logic inst30_in,
                         input logic [2:0] funct3_in, input alu_op_t exp);

        alu_type = alu_type_in;
        inst30 = inst30_in;
        funct3 = funct3_in;

        #1;
        checks++;
        if (alu_op !== exp)
            $fatal(1, "FAIL: alu_type=%b inst30=%b funct3=%b -> alu_op=%b (%s), expected %b (%s)",
                   alu_type_in, inst30_in, funct3_in, alu_op, alu_op.name(), exp, exp.name());

    endtask

    function automatic alu_op_t expected_op(input alu_type_t t, input logic i30,
                                            input logic [2:0] f3, output logic legal);
        legal = 1'b1;
        expected_op = ALU_ADD;
        if (t == TYPE_R || t == TYPE_I) begin
            case (f3)
                3'b000: expected_op = (t == TYPE_R && i30) ? ALU_SUB : ALU_ADD;
                3'b001: expected_op = ALU_SLL;
                3'b010: expected_op = ALU_SLT;
                3'b011: expected_op = ALU_SLTU;
                3'b100: expected_op = ALU_XOR;
                3'b101: expected_op = i30 ? ALU_SRA : ALU_SRL;
                3'b110: expected_op = ALU_OR;
                3'b111: expected_op = ALU_AND;
                default: ;
            endcase
            if (t == TYPE_R && i30 && f3 != 3'b000 && f3 != 3'b101)
                legal = 1'b0;
        end
    endfunction

    initial begin
        alu_op_t exp;
        logic legal;

        $dumpfile("build/alu_control.fst");
        $dumpvars;

        // 1. Named cases first, so a failure here points straight at the rule that broke.
        //    addi with a negative immediate: inst[30] = 1 is an immediate bit, must stay ADD.
        check(TYPE_I,   1'b1, 3'b000, ALU_ADD);
        //    srai vs srli: the only I-type case where inst[30] is trusted.
        check(TYPE_I,   1'b1, 3'b101, ALU_SRA);
        check(TYPE_I,   1'b0, 3'b101, ALU_SRL);
        //    sub vs add, sra vs srl: R-type always trusts inst[30].
        check(TYPE_R,   1'b1, 3'b000, ALU_SUB);
        check(TYPE_R,   1'b0, 3'b000, ALU_ADD);
        check(TYPE_R,   1'b1, 3'b101, ALU_SRA);
        //    ADD type ignores everything (e.g. lw whose offset has bit 10 set, funct3 = 010).
        check(TYPE_ADD, 1'b1, 3'b010, ALU_ADD);

        // 2. Exhaustive sweep: every alu_type (including unused 2'b11 -> default),
        //    every funct3, both inst30 values. Illegal R-type encodings are skipped.
        for (int t = 0; t < 4; t++) begin
            for (int i = 0; i < 2; i++) begin
                for (int f = 0; f < 8; f++) begin
                    exp = expected_op(alu_type_t'(t[1:0]), i[0], f[2:0], legal);
                    if (legal)
                        check(alu_type_t'(t[1:0]), i[0], f[2:0], exp);
                end
            end
        end

        $display("PASS (%0d checks)", checks);
        $finish;
    end

endmodule
