# Instruction words for tb/tb_main_decoder.sv.
# Not a runnable program: assemble and read the encodings from the disassembly:
#   riscv-none-elf-gcc -c -march=rv32im_zicsr_zifencei -mabi=ilp32 decoder_vectors.S -o v.o
#   riscv-none-elf-objdump -d -M no-aliases v.o
# The M/Zicsr/Zifencei extensions are enabled only so the assembler accepts the
# deliberately illegal mul/csr*/fence.i vectors; the core implements plain RV32I.
# Register fields are non-zero so a decoder that accidentally looks at rd/rs1/rs2
# (or at immediate bits) is exposed.

    .section .text.init, "ax"
    .globl _start
_start:
    # ---- OP (R-type) ----
    add   x3, x1, x2
    sub   x3, x1, x2
    sll   x3, x1, x2
    slt   x3, x1, x2
    sltu  x3, x1, x2
    xor   x3, x1, x2
    srl   x3, x1, x2
    sra   x3, x1, x2
    or    x3, x1, x2
    and   x3, x1, x2

    # ---- OP-IMM ----
    addi  x3, x1, -5           # inst[30] = 1 as an immediate bit: still legal
    slti  x3, x1, -5
    sltiu x3, x1, -5
    xori  x3, x1, -5
    ori   x3, x1, -5
    andi  x3, x1, -1           # inst[31:25] = 1111111: must not be funct7-checked
    slli  x3, x1, 31
    srli  x3, x1, 31
    srai  x3, x1, 31

    # ---- BRANCH ----
    beq   x1, x2, .+8
    bne   x1, x2, .+8
    blt   x1, x2, .+8
    bge   x1, x2, .+8
    bltu  x1, x2, .+8
    bgeu  x1, x2, .+8

    # ---- LOAD ----
    lb    x3, -4(x1)
    lh    x3, -4(x1)
    lw    x3, -4(x1)
    lbu   x3, -4(x1)
    lhu   x3, -4(x1)

    # ---- STORE ----
    sb    x2, -4(x1)
    sh    x2, -4(x1)
    sw    x2, -4(x1)

    # ---- U / J ----
    lui   x3, 0xFFFFF
    auipc x3, 0x12345
    jal   x1, .+2048
    jalr  x1, -4(x2)

    # ---- MISC-MEM / SYSTEM (legal) ----
    fence
    .word 0x0ff1008f           # fence with rd = x1, rs1 = x2: spec says ignore -> legal
    ecall
    ebreak

    # ---- Illegal: unknown opcodes ----
    .word 0x00000000           # all zeros: spec-defined illegal
    .word 0xffffffff           # opcode 1111111
    .word 0x00010001           # inst[1:0] = 01: a compressed encoding

    # ---- Illegal: reserved encodings inside valid opcodes ----
    mul   x3, x1, x2           # OP, funct7 = 0000001 (M extension)
    .word 0x402091b3           # sll with funct7 = 0100000
    .word 0x4020c1b3           # xor with funct7 = 0100000
    .word 0x40009193           # slli with inst[30] = 1
    .word 0x02009193           # slli with inst[25] = 1 (shamt 32: RV64 only)
    .word 0x0200d193           # srli with inst[25] = 1
    .word 0x4200d193           # srai with inst[25] = 1
    .word 0xffc110e7           # jalr with funct3 = 001
    .word 0x0020a463           # branch funct3 = 010
    .word 0x0020b463           # branch funct3 = 011
    .word 0xffc0b183           # load funct3 = 011 (ld, RV64)
    .word 0xffc0e183           # load funct3 = 110 (lwu, RV64)
    .word 0xffc0f183           # load funct3 = 111
    .word 0xfe20be23           # store funct3 = 011 (sd, RV64)
    .word 0xfe20ce23           # store funct3 = 100
    fence.i                    # MISC-MEM funct3 = 001 (Zifencei)
    csrrw x3, mscratch, x1     # SYSTEM funct3 = 001
    csrrs x3, mhartid, x0      # = csrr x3, mhartid (riscv-tests startup does this)
    csrrwi x3, mscratch, 5     # SYSTEM funct3 = 101
    mret
    wfi
    .word 0x000000f3           # ecall with rd = x1
    .word 0x00108073           # ebreak with rs1 = x1
    .word 0x00200073           # SYSTEM imm = 2 (old uret): reserved
