#include <stdio.h>
#include <stdlib.h>
#include <assert.h>
#include <ctype.h>
#include "ff.h"
#include "ccd.h"

#define SZ_ROW 64
#define SZ_COL (128 + 2)

static FATFS fatfs;
static FIL imageFile;

static char fileData[65536];
static char buffer[SZ_ROW][SZ_COL];

static unsigned rowIndex;
static unsigned colIndex;

/*--------------------------------------------------------------------------*/

static void checkResult(FRESULT result)
{
    if (result != FR_OK) {
        printf("SD Error: %d\r\n", (int)result);
        exit(1);
    }
}

/*--------------------------------------------------------------------------*/

void CcdInitialize(const char *imageFileName)
{
    (void)imageFileName;

    checkResult(f_mount(&fatfs, "0:/", 1));

    rowIndex = -1;
    colIndex = -1;
}

/*--------------------------------------------------------------------------*/

void CcdCapture(void)
{
    UINT bytesRead;
    UINT fileSize;
    char *ptr;
    char *end;
    long pixel;

    checkResult(f_open(&imageFile,
                       "0:/image.txt",
                       FA_READ));

    if (f_size(&imageFile) >= sizeof(fileData)) {
        printf("Image file too large\r\n");
        exit(1);
    }

    fileSize = (UINT)f_size(&imageFile);

    checkResult(f_read(&imageFile,
                       fileData,
                       fileSize,
                       &bytesRead));

    checkResult(f_close(&imageFile));

    if (bytesRead != fileSize) {
        printf("Image read incomplete\r\n");
        exit(1);
    }

    fileData[bytesRead] = '\0';

    ptr = fileData;

    for (rowIndex = 0; rowIndex < SZ_ROW; rowIndex++) {

        for (colIndex = 0; colIndex < SZ_COL; colIndex++) {

            pixel = strtol(ptr, &end, 10);

            if (ptr == end || pixel < -128 || pixel > 127) {
                printf("Image data error\r\n");
                exit(1);
            }

            buffer[rowIndex][colIndex] = (char)pixel;

            ptr = end;
        }
    }

    while (isspace((unsigned char)*ptr)) {
        ptr++;
    }

    if (*ptr != '\0') {
        printf("Extra image data\r\n");
        exit(1);
    }

    rowIndex = 0;
    colIndex = 0;
}

/*--------------------------------------------------------------------------*/

char CcdPopPixel(void)
{
    char pixel;

    assert(rowIndex != (unsigned)-1);
    assert(colIndex != (unsigned)-1);

    pixel = buffer[rowIndex][colIndex];

    if (++colIndex == SZ_COL) {

        colIndex = 0;

        if (++rowIndex == SZ_ROW) {

            colIndex = -1;
            rowIndex = -1;
        }
    }

    return pixel;
}
