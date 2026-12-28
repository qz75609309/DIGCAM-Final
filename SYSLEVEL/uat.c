#include <stdio.h>

void UatInitialize(const char *outputFileName) {
    (void)outputFileName;
}

void UatSend(char d) {
    printf("%i\n", (int)d);
}
