volatile int nzadd_results[5];
volatile int nzadd_passed = 0;
volatile unsigned int nzadd_done = 0;

static int nzadd(int h, int base)
{
    int result;

    asm volatile (
        "nzadd %0, %1, %2"
        : "=r"(result)
        : "r"(h), "r"(base)
    );

    return result;
}

int main(void)
{
    int h[] = {0, 1, 7, -1, -8};
    int expected[] = {1000, 1008, 1008, 1008, 1008};

    for (int i = 0; i < 5; i++) {
        nzadd_results[i] = nzadd(h[i], 1000);

        if (nzadd_results[i] == expected[i])
            nzadd_passed++;
    }

    nzadd_done = 0x4e5a4144;

    while (1) {
        asm volatile ("nop");
    }
}
