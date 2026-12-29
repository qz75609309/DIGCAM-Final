#include <stdio.h>
#include <stdlib.h>
#include "ff.h"
#include "uat.h"

static FIL outputFile;
static FRESULT result;

/*--------------------------------------------------------------------------*/

void UatInitialize(const char *outputFileName)
{
    (void)outputFileName;

    result = f_open(&outputFile,
                    "0:/uat_out.txt",
                    FA_CREATE_ALWAYS | FA_WRITE);

    if (result != FR_OK) {
        printf("Output file open error: %d\r\n", (int)result);
        exit(1);
    }
}

/*--------------------------------------------------------------------------*/

void UatSend(char d)
{
    char text[16];
    int length;
    UINT bytesWritten;

    length = snprintf(text, sizeof(text), "%i\r\n", (int)d);

    if (length < 0 || length >= (int)sizeof(text)) {
        printf("Output format error\r\n");
        exit(1);
    }

    result = f_write(&outputFile,
                     text,
                     (UINT)length,
                     &bytesWritten);

    if (result != FR_OK || bytesWritten != (UINT)length) {
        printf("SD write error\r\n");
        exit(1);
    }
}

/*--------------------------------------------------------------------------*/

void UatClose(void)
{
    result = f_close(&outputFile);

    if (result != FR_OK) {
        printf("Output file close error\r\n");
        exit(1);
    }

    printf("SD_WRITE_SUCCESS\r\n");
}
