/* jal/jalr: link = PC + 4, backward jal, jalr offset (positive, negative), bit 0 cleared,
   rd == rs1 (target uses the old value), and a call/return pair. */
#include "test_macros.h"

    TEST_BEGIN

    /* 1: jal writes the return address. */
    jal     x1, 1f
ret1:
    li      a0, 1
    j       fail
1:  LA_ABS  x2, ret1
    CHECK_REG 1, x1, x2

    /* 2: backward jal. */
    li      x5, 0
    j       2f
back:
    li      x5, 0x55
    j       3f
2:  jal     x0, back
3:  CHECK   2, x5, 0x55

    /* 3: jalr with a positive offset, and its link. */
    LA_ABS  x6, tgt3 - 8
    jalr    x1, 8(x6)
ret3:
    li      a0, 3
    j       fail
tgt3:
    LA_ABS  x2, ret3
    CHECK_REG 4, x1, x2

    /* 5: odd target: bit 0 must be cleared. */
    LA_ABS  x6, tgt5 + 1
    jalr    x0, 0(x6)
    li      a0, 5
    j       fail
tgt5:

    /* 6: negative offset. */
    LA_ABS  x6, tgt6 + 16
    jalr    x0, -16(x6)
    li      a0, 6
    j       fail
tgt6:

    /* 7: rd == rs1: jump uses the old x7, then x7 = return address. */
    LA_ABS  x7, tgt7
    jalr    x7, 0(x7)
ret7:
    li      a0, 7
    j       fail
tgt7:
    LA_ABS  x2, ret7
    CHECK_REG 8, x7, x2

    /* 9: call and return. */
    li      x9, 0
    jal     ra, func
    CHECK   9, x9, 42

    TEST_PASS

func:
    li      x9, 42
    jalr    x0, 0(ra)
