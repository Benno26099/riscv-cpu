/* fence is a NOP, and ecall (not just ebreak) ends the program. */
#include "test_macros.h"

    TEST_BEGIN
    li      x1, 7
    fence
    fence   rw, rw
    CHECK   1, x1, 7

    li      a0, 0
    ecall

fail:
    ebreak
