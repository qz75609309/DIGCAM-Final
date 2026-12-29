#include <stdio.h>
#include <stdint.h>

static uint64_t nzadd(uint64_t h, uint64_t base)
{
    uint64_t result;

    asm volatile (
        "nzadd %0, %1, %2"
        : "=r"(result)
        : "r"(h), "r"(base)
    );

    return result;
}

int main(void)
{
    uint64_t inputs[] = {0, 1, 7, -1, -8};
    uint64_t base = 1000;

    for (int i = 0; i < 5; i++) {
        uint64_t h = inputs[i];
        uint64_t expected = base + ((h != 0) ? 8 : 0);
        uint64_t result = nzadd(h, base);

        printf("h=%lld, base=%llu, result=%llu, expected=%llu\n",
               (long long)h,
               (unsigned long long)base,
               (unsigned long long)result,
               (unsigned long long)expected);

        if (result != expected) {
            printf("[FAILED]\n");
            return 1;
        }
    }

    printf("[PASSED] 5 checks\n");
    return 0;
}
