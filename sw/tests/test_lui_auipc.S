/* lui (operand A = 0) and auipc (operand A = PC), checked against link-time addresses. */
#include "test_macros.h"

    TEST_BEGIN
    li      x1, 0x5555               # non-zero in case lui wrongly adds rs1

    lui     x3, 0x12345
    CHECK   1, x3, 0x12345000
    lui     x3, 0xFFFFF
    CHECK   2, x3, 0xFFFFF000
    lui     x3, 0x80000
    CHECK   3, x3, 0x80000000

here:
    auipc   x3, 0
    LA_ABS  x4, here
    CHECK_REG 4, x3, x4

here2:
    auipc   x3, 1
    LA_ABS  x4, here2
    li      x5, 0x1000
    add     x4, x4, x5
    CHECK_REG 5, x3, x4

here3:
    auipc   x3, 0xFFFFF              # PC - 0x1000, wrapping below 0
    LA_ABS  x4, here3
    li      x5, 0x1000
    add     x3, x3, x5
    CHECK_REG 6, x3, x4

    TEST_PASS
