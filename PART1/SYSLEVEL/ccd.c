#include <stdio.h>
#include <assert.h>
#include "ccd.h"
#include "image_data.h"

static signed char buffer[SZ_ROW][SZ_COL];
static unsigned rowIndex;
static unsigned colIndex;

void CcdInitialize(const char *imageFileName) {
    (void)imageFileName;
    rowIndex = 0;
    colIndex = 0;
}

void CcdCapture(void) {
    unsigned i, j;

    for (i = 0; i < SZ_ROW; i++) {
        for (j = 0; j < SZ_COL; j++) {
            buffer[i][j] = image_data[i][j];
        }
    }

    rowIndex = 0;
    colIndex = 0;
}

char CcdPopPixel(void) {
    char pixel;

    assert(rowIndex < SZ_ROW);
    assert(colIndex < SZ_COL);

    pixel = buffer[rowIndex][colIndex];

    if (++colIndex == SZ_COL) {
        colIndex = 0;
        if (++rowIndex == SZ_ROW) {
            colIndex = SZ_COL;
            rowIndex = SZ_ROW;
        }
    }

    return pixel;
}
