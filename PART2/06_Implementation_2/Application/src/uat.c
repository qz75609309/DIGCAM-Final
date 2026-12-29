/* All Rights Reserved - 2000 */

#include <stdio.h>
#include "uat.h"

void UatInitialize(const char *outputFileName)
{
    (void)outputFileName;
}

void UatSend(char d)
{
    printf("%d\n", (int)(signed char)d);
}
