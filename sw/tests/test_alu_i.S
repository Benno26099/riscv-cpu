/* I-type ALU: immediate sign extension and range, sltiu with a negative immediate, shifts. */
#include "test_macros.h"

    TEST_BEGIN
    li      x1, 7
    li      x8, -1
    li      x9, 0x80000000

    addi    x3, x1, -12
    CHECK   1, x3, -5
    addi    x3, x0, 2047
    CHECK   2, x3, 2047
    addi    x3, x0, -2048
    CHECK   3, x3, 0xFFFFF800

    slti    x3, x1, 8
    CHECK   4, x3, 1
    slti    x3, x1, -1
    CHECK   5, x3, 0
    slti    x3, x8, 0
    CHECK   6, x3, 1
    sltiu   x3, x1, -1
    CHECK   7, x3, 1                # imm sign-extends to 0xFFFFFFFF, then compares unsigned
    sltiu   x3, x8, 5
    CHECK   8, x3, 0

    xori    x3, x1, -1
    CHECK   9, x3, 0xFFFFFFF8       # not
    ori     x3, x1, 0x700
    CHECK   10, x3, 0x707
    andi    x3, x8, 0x7FF
    CHECK   11, x3, 0x7FF
    andi    x3, x8, -2048
    CHECK   12, x3, 0xFFFFF800

    slli    x3, x1, 31
    CHECK   13, x3, 0x80000000
    srli    x3, x9, 31
    CHECK   14, x3, 1
    srai    x3, x9, 31
    CHECK   15, x3, 0xFFFFFFFF
    srli    x3, x8, 4
    CHECK   16, x3, 0x0FFFFFFF
    srai    x3, x9, 4
    CHECK   17, x3, 0xF8000000

    TEST_PASS
