/* End-to-end C test (linked with sw/crt0.S): main's return value is a0 at ebreak.
   Exercises the compiler's code: loops, calls, arrays, .data/.bss, libgcc multiply. */

static int fib(int n)
{
    return n < 2 ? n : fib(n - 1) + fib(n - 2);
}

static unsigned table[8] = {9, 3, 7, 1, 8, 2, 6, 4};
static unsigned zeroed[4];

int main(void)
{
    if (fib(10) != 55)
        return 1;

    for (int i = 0; i < 8; i++)
        for (int j = 0; j < 7 - i; j++)
            if (table[j] > table[j + 1]) {
                unsigned t = table[j];
                table[j] = table[j + 1];
                table[j + 1] = t;
            }
    for (int i = 0; i < 7; i++)
        if (table[i] > table[i + 1])
            return 2;

    for (int i = 0; i < 4; i++)
        if (zeroed[i] != 0)
            return 3;

    volatile int a = 1234, b = -56;
    if (a * b != -69104)
        return 4;

    volatile signed char sc = -5;
    volatile unsigned short us = 0xBEEF;
    if (sc + 0 != -5 || us + 0 != 0xBEEF)
        return 5;

    return 0;
}
