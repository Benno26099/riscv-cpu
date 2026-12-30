# Pipeline register fields (M3)

Field list for the four pipeline registers. `x` means the register holds the field;
"Used by" is the last stage that needs it, after which it is dropped.
`BRAM` = held in a memory's own read register, costs no pipeline flip-flops.

| Field           | Bits | IF/ID | ID/EX | EX/MEM | MEM/WB | Used by |
|-----------------|-----:|:-----:|:-----:|:------:|:------:|---------|
| **Data**        |      |       |       |        |        |         |
| `pc`            | 32   | x     | x     |        |        | ID branch-target adder; EX `sel_a` (auipc) |
| `pc_plus4`      | 32   | x     | x     | x      | x      | WB mux (jal/jalr return address) |
| `inst`          | 32   | BRAM  |       |        |        | ID decoder, register addresses, `imm_gen`, `alu_control` (held in the IMEM BRAM read register) |
| `rs1_data`      | 32   |       | x     |        |        | EX `sel_a`, `branch_comp` |
| `rs2_data`      | 32   |       | x     |        |        | EX `sel_b`, `branch_comp`, LSU write data |
| `imm`           | 32   |       | x     |        |        | EX `sel_b` |
| `branch_target` | 32   |       | x     |        |        | EX → PC mux on a taken branch |
| `alu_res`       | 32   |       |       | x      | x      | MEM `load_extend` `[1:0]`; WB mux (EX also drives the LSU address) |
| `lsu_data`      | 32   |       |       | BRAM   |        | MEM `load_extend` (held in the DMEM BRAM read register, no EX/MEM flip-flops) |
| `ld_extend`     | 32   |       |       |        | x      | WB mux |
| `rd`            | 5    |       | x     | x      | x      | WB register-file write address |
| `funct3`        | 3    |       | x     | x      |        | EX `branch_comp`, LSU; MEM `load_extend` |
| **Control**     |      |       |       |        |        |         |
| `alu_op`        | 4    |       | x     |        |        | EX ALU |
| `sel_a`         | 2    |       | x     |        |        | EX operand-A mux |
| `sel_b`         | 1    |       | x     |        |        | EX operand-B mux |
| `branch`        | 1    |       | x     |        |        | EX `pc_sel` (with `taken_ex`) |
| `jalr`          | 1    |       | x     |        |        | EX `pc_sel` |
| `mem_we`        | 1    |       | x     |        |        | EX LSU (BRAM writes at the EX/MEM edge) |
| `wb_sel`        | 2    |       | x     | x      | x      | WB mux |
| `reg_we`        | 1    |       | x     | x      | x      | WB register-file write enable |
| `halt`          | 1    |       | x     | x      | x      | WB core output, `tb_top` |
| `illegal`       | 1    |       | x     | x      | x      | WB core output, `tb_top` |
| **Total bits**  | 462  | 64    | 215   | 77     | 106    | |

Used only in ID, never carried: `jal`, `imm_sel`, `alu_type`, `inst30`.

## Decided (2026-12-30)

1. Branch target carried in ID/EX; adder in ID also gives `jal` its target.
2. Redirect priority: EX (taken branch / `jalr`) > ID (`jal`) > PC+4.
3. `alu_control` in ID; ID/EX carries `alu_op`.
4. IMEM is synchronous BRAM addressed by `pc_if`; its read register is the IF/ID `inst` field, so `inst_id` pairs with `pc_id`. Resets to NOP.
5. DMEM is synchronous BRAM, addressed straight from EX (`alu_res_ex`, `rs2_data_ex`, `mem_we_ex`, `funct3_ex`); reads/writes at the EX/MEM edge, read data valid in MEM. Longer EX, shorter load-use penalty in M4.
6. `load_extend` in MEM; MEM/WB holds `ld_extend`.
7. Register file is write-first with the x0 mux outermost: `out = (raddr == 0) ? 0 : (hit ? wb_data_wb : regs[raddr])`, `hit = reg_we_wb && rd_wb == raddr`. (A `j` = `jal x0` in WB must not leak `pc_plus4` into an x0 read — add that case to `test_x0.S`.)

## NOPs the M3 programs need

| Situation | NOPs | Why |
|---|:-:|---|
| Register producer → consumer (ALU op, load, `jal` link) | 2 | Producer writes in WB; write-first lets ID read it the same cycle. Also applies to branch/`jalr`/store operands. |
| After a branch (taken or not) | 2 | Resolved in EX; the two younger fetches run regardless. |
| After a `jalr` | 2 | Target from the ALU in EX. |
| After a `jal` | 1 | Redirects in ID; its return address points at the NOP (harmless). |
| Store → load, same address | 0 | Both use the BRAM at their own EX/MEM edge, in order. |
| Before `ebreak` | 0 | `tb_top` checks a0 when `ebreak` reaches WB. |

The `test_macros.h` macros need these NOPs too (e.g. between `li t6, val` and `bne` in `CHECK`, and 2 after the `bne`).

## Reset loads bubbles

On `rst`, ID/EX, EX/MEM and MEM/WB load 0 into `reg_we`, `mem_we`, `branch`, `jalr`, `halt`, `illegal` (data fields need no reset). The IMEM BRAM output register (= IF/ID `inst`) resets to `0x00000013` (NOP). While `rst` is held the pipeline fills with bubbles, not copies of the first instruction; at release the BRAM captures `IMEM_BASE` and IF/ID captures the same PC. In M4, flush = the same "zero the enables" on demand.

Prove it with: `+verilator+rand+reset+2` across several seeds; a test whose first instruction is non-idempotent (`addi x1, x1, 1`, check `x1 == 1`); a `tb_top` assertion that nothing commits in the first cycles after reset.
