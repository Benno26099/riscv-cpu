/* x0: every kind of write is discarded, and x0 always reads 0 as a source. */
#include "test_macros.h"

    .section .data
    .balign 4
val:
    .word   0x12345678

    TEST_BEGIN
    li      x1, 7

    addi    x0, x0, 5
    CHECK   1, x0, 0
    add     x0, x1, x1
    CHECK   2, x0, 0
    lui     x0, 0x12345
    CHECK   3, x0, 0
    LA_ABS  x2, val
    lw      x0, 0(x2)
    CHECK   4, x0, 0
    jal     x0, 1f
1:  CHECK   5, x0, 0

    add     x3, x0, x1
    CHECK   6, x3, 7
    sub     x3, x0, x1
    CHECK   7, x3, -7
    CHECK   8, x1, 7                 # x0 writes did not land elsewhere

    TEST_PASS
