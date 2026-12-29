#include <stdio.h>
#include "uat.h"

void UatInitialize(const char *outputFileName)
{
    (void)outputFileName;
}

void UatSend(char d)
{
    printf("%i\n", (int)d);
}
