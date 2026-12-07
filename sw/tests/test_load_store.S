/* Loads and stores: .data preload (+DMEM=), every load size at every aligned offset with
   sign/zero extension, byte/half stores leaving the other lanes untouched, neighbouring
   words untouched, and a negative offset. */
#include "test_macros.h"

    .section .data
    .balign 4
buf:
    .word   0x80FF7F01
    .word   0x11223344
    .word   0
    .word   0

    TEST_BEGIN
    LA_ABS  x20, buf

    lw      x3, 0(x20)
    CHECK   1, x3, 0x80FF7F01        # preloaded from dmem.hex
    lw      x3, 4(x20)
    CHECK   2, x3, 0x11223344

    lb      x3, 0(x20)
    CHECK   3, x3, 0x01
    lb      x3, 1(x20)
    CHECK   4, x3, 0x7F
    lb      x3, 2(x20)
    CHECK   5, x3, -1
    lb      x3, 3(x20)
    CHECK   6, x3, -128
    lbu     x3, 2(x20)
    CHECK   7, x3, 0xFF
    lbu     x3, 3(x20)
    CHECK   8, x3, 0x80

    lh      x3, 0(x20)
    CHECK   9, x3, 0x7F01
    lh      x3, 2(x20)
    CHECK   10, x3, 0xFFFF80FF
    lhu     x3, 2(x20)
    CHECK   11, x3, 0x80FF
    lhu     x3, 0(x20)
    CHECK   12, x3, 0x7F01

    li      x5, 0xAABBCCDD
    sb      x5, 8(x20)
    lw      x3, 8(x20)
    CHECK   13, x3, 0x000000DD
    sb      x5, 9(x20)
    lw      x3, 8(x20)
    CHECK   14, x3, 0x0000DDDD
    sb      x5, 10(x20)
    lw      x3, 8(x20)
    CHECK   15, x3, 0x00DDDDDD
    sb      x5, 11(x20)
    lw      x3, 8(x20)
    CHECK   16, x3, 0xDDDDDDDD

    li      x6, 0xBEEF
    sh      x6, 12(x20)
    lw      x3, 12(x20)
    CHECK   17, x3, 0x0000BEEF
    sh      x6, 14(x20)
    lw      x3, 12(x20)
    CHECK   18, x3, 0xBEEFBEEF

    sw      x5, 8(x20)
    lw      x3, 8(x20)
    CHECK   19, x3, 0xAABBCCDD
    lw      x3, 4(x20)
    CHECK   20, x3, 0x11223344        # neighbours untouched
    lw      x3, 0(x20)
    CHECK   21, x3, 0x80FF7F01

    addi    x21, x20, 8
    lw      x3, -4(x21)
    CHECK   22, x3, 0x11223344

    TEST_PASS
