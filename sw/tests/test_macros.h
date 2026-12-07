/*
 * test_macros.h — shared by the directed tests sw/tests/test_*.S (run with make sim-all).
 *
 * Convention (tb/tb_top.sv): the program ends with ebreak/ecall; a0 (x10) = 0 means PASS,
 * otherwise a0 is the number of the first failing check.
 * The macros use a0 and t6 (x31) as scratch: never keep a value under test in either.
 */

    .macro TEST_BEGIN
    .section .text.init, "ax"
    .globl _start
_start:
    .endm

    /* Fail with a0 = n unless reg == val. */
    .macro CHECK n, reg, val
    li      a0, \n
    li      t6, \val
    bne     \reg, t6, fail
    .endm

    /* Fail with a0 = n unless reg1 == reg2. */
    .macro CHECK_REG n, reg1, reg2
    li      a0, \n
    bne     \reg1, \reg2, fail
    .endm

    /* Fail with a0 = n unless the branch is taken. */
    .macro TAKEN n, br, r1, r2
    li      a0, \n
    \br     \r1, \r2, 1f
    j       fail
1:
    .endm

    /* Fail with a0 = n if the branch is taken. */
    .macro NOT_TAKEN n, br, r1, r2
    li      a0, \n
    \br     \r1, \r2, fail
    .endm

    /* Absolute address of a symbol without auipc (so auipc can be tested against it). */
    .macro LA_ABS reg, sym
    lui     \reg, %hi(\sym)
    addi    \reg, \reg, %lo(\sym)
    .endm

    .macro TEST_PASS
    li      a0, 0
    ebreak
fail:
    ebreak
    .endm
