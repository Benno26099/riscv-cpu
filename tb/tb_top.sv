module tb_top;

    logic clk = 1'b0;
    always #5 clk = ~clk;

    logic rst;

    logic halt;
    logic illegal;

    rv32i_core dut(.*);

    int max_cycles = 100000;
    int cycles = 0;
    bit trace;

    initial begin
        string imem_file;
        int fd;

        $dumpfile("build/top.fst");
        $dumpvars;

        if (!$value$plusargs("IMEM=%s", imem_file))
            $fatal(1, "FAIL: no +IMEM=<hex> given (use make sim PROG=...)");
        fd = $fopen(imem_file, "r");
        if (fd == 0)
            $fatal(1, "FAIL: cannot open %s", imem_file);
        $fclose(fd);

        void'($value$plusargs("MAX_CYCLES=%d", max_cycles));
        trace = $test$plusargs("TRACE");

        // 1. Reset for two cycles.
        rst = 1'b1;
        repeat (2) @(posedge clk);
        #1;
        rst = 1'b0;

        // 2. Run. halt/illegal describe the instruction currently at the PC.
        forever begin
            if (trace)
                $display("%8d  pc=%h  inst=%h", cycles, dut.pc_address, dut.inst);

            if (illegal)
                $fatal(1, "FAIL: illegal instruction %h at pc=%h after %0d cycles",
                       dut.inst, dut.pc_address, cycles);

            if (halt) begin
                if (dut.u_register_file.regs[10] != 32'd0)
                    $fatal(1, "FAIL: a0=%0d (0x%h) at halt, pc=%h after %0d cycles",
                           dut.u_register_file.regs[10], dut.u_register_file.regs[10],
                           dut.pc_address, cycles);
                else begin
                    $display("PASS: halted at pc=%h after %0d cycles", dut.pc_address, cycles);
                    $finish;
                    break;
                end
            end

            if (cycles >= max_cycles)
                $fatal(1, "FAIL: no halt after %0d cycles, pc=%h", cycles, dut.pc_address);

            @(posedge clk);
            #1;
            cycles++;
        end
    end

endmodule
