/* R-type ALU: every operation, operand order, wrap-around, signed vs unsigned, shift amount = rs2[4:0]. */
#include "test_macros.h"

    TEST_BEGIN
    li      x1, 7
    li      x2, 10
    li      x4, 0x7FFFFFFF
    li      x5, 1
    li      x6, 33
    li      x7, 31
    li      x8, -1
    li      x9, 0x80000000

    add     x3, x1, x2
    CHECK   1, x3, 17
    sub     x3, x1, x2
    CHECK   2, x3, -3
    sub     x3, x2, x1
    CHECK   3, x3, 3
    add     x3, x4, x5
    CHECK   4, x3, 0x80000000       # wraps, no overflow trap

    sll     x3, x1, x2
    CHECK   5, x3, 7168
    sll     x3, x1, x6
    CHECK   6, x3, 14               # 33 & 31 = 1

    slt     x3, x8, x1
    CHECK   7, x3, 1                # -1 < 7 signed
    sltu    x3, x8, x1
    CHECK   8, x3, 0                # 0xFFFFFFFF > 7 unsigned
    slt     x3, x1, x8
    CHECK   9, x3, 0
    sltu    x3, x1, x8
    CHECK   10, x3, 1
    slt     x3, x1, x1
    CHECK   11, x3, 0

    xor     x3, x1, x2
    CHECK   12, x3, 13
    srl     x3, x9, x6
    CHECK   13, x3, 0x40000000      # shift by 33 & 31 = 1, zero fill
    sra     x3, x9, x6
    CHECK   14, x3, 0xC0000000      # sign fill
    sra     x3, x9, x2
    CHECK   15, x3, 0xFFE00000
    srl     x3, x9, x7
    CHECK   16, x3, 1
    or      x3, x1, x2
    CHECK   17, x3, 15
    and     x3, x1, x2
    CHECK   18, x3, 2

    TEST_PASS
