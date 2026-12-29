/* All Rights Reserved - 2000 */

#include <stdio.h>
#include <stdlib.h>
#include <ctype.h>
#include "ff.h"
#include "ccd.h"

#define SZ_ROW 64
#define SZ_COL 130
#define TEXT_MAX 65536

static FATFS fs;
static FIL imageFile;

static char textBuffer[TEXT_MAX + 1];
static signed char buffer[SZ_ROW][SZ_COL];

static const char *fileName;
static unsigned int pixelIndex;

/* SD card error handling */
static void CcdError(const char *message)
{
    printf("CCD_ERROR: %s\r\n", message);

    while (1) {
    }
}

/* Initialize SD card */
void CcdInitialize(const char *imageFileName)
{
    FRESULT res;

    fileName = imageFileName;

    res = f_mount(&fs, "0:/", 1);

    if (res != FR_OK) {
        CcdError("SD mount failed");
    }

    pixelIndex = SZ_ROW * SZ_COL;
}

/* Read image.txt from SD card */
void CcdCapture(void)
{
    FRESULT res;
    UINT bytesRead;
    UINT fileSize;

    char *ptr;
    char *end;

    long pixel;
    unsigned int row;
    unsigned int col;

    res = f_open(&imageFile, fileName, FA_READ);

    if (res != FR_OK) {
        CcdError("Cannot open image.txt");
    }

    if (f_size(&imageFile) > TEXT_MAX) {
        f_close(&imageFile);
        CcdError("Image text file too large");
    }

    fileSize = (UINT)f_size(&imageFile);

    res = f_read(&imageFile,
                 textBuffer,
                 fileSize,
                 &bytesRead);

    if (res != FR_OK || bytesRead != fileSize) {
        f_close(&imageFile);
        CcdError("Image read failed");
    }

    if (f_close(&imageFile) != FR_OK) {
        CcdError("Image close failed");
    }

    textBuffer[bytesRead] = '\0';

    ptr = textBuffer;

    for (row = 0; row < SZ_ROW; row++) {

        for (col = 0; col < SZ_COL; col++) {

            pixel = strtol(ptr, &end, 10);

            if (ptr == end ||
                pixel < -128 ||
                pixel > 127) {

                CcdError("Invalid image pixel");
            }

            buffer[row][col] = (signed char)pixel;

            ptr = end;
        }
    }

    while (isspace((unsigned char)*ptr)) {
        ptr++;
    }

    if (*ptr != '\0') {
        CcdError("Unexpected extra image data");
    }

    pixelIndex = 0;
}

/* Return one raw pixel */
char CcdPopPixel(void)
{
    unsigned int row;
    unsigned int col;

    if (pixelIndex >= SZ_ROW * SZ_COL) {
        CcdError("Pixel index overflow");
    }

    row = pixelIndex / SZ_COL;
    col = pixelIndex % SZ_COL;

    pixelIndex++;

    return (char)buffer[row][col];
}
