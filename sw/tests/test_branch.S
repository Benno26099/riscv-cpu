/* Branches: every condition taken and not taken, equal operands, signed vs unsigned,
   a backward loop, and a far forward target (imm[11] lives in inst[7]). */
#include "test_macros.h"

    TEST_BEGIN
    li      x1, 7
    li      x2, 10
    li      x8, -1

    TAKEN       1, beq,  x1, x1
    NOT_TAKEN   2, beq,  x1, x2
    TAKEN       3, bne,  x1, x2
    NOT_TAKEN   4, bne,  x1, x1

    TAKEN       5, blt,  x1, x2
    NOT_TAKEN   6, blt,  x2, x1
    NOT_TAKEN   7, blt,  x1, x1
    TAKEN       8, blt,  x8, x1      # -1 < 7 signed

    TAKEN       9, bge,  x2, x1
    TAKEN      10, bge,  x1, x1
    NOT_TAKEN  11, bge,  x1, x2
    NOT_TAKEN  12, bge,  x8, x1

    TAKEN      13, bltu, x1, x2
    NOT_TAKEN  14, bltu, x8, x1      # 0xFFFFFFFF > 7 unsigned
    TAKEN      15, bltu, x1, x8
    NOT_TAKEN  16, bltu, x1, x1

    TAKEN      17, bgeu, x2, x1
    TAKEN      18, bgeu, x1, x1
    TAKEN      19, bgeu, x8, x1
    NOT_TAKEN  20, bgeu, x1, x8

    /* Backward branch: sum 5 + 4 + 3 + 2 + 1. */
    li      x3, 0
    li      x4, 5
loop:
    add     x3, x3, x4
    addi    x4, x4, -1
    bne     x4, x0, loop
    CHECK   21, x3, 15

    /* Far forward branch: skipped bytes are zeros, which would be illegal if executed. */
    li      a0, 22
    beq     x0, x0, far
    .skip   3000
far:

    TEST_PASS
