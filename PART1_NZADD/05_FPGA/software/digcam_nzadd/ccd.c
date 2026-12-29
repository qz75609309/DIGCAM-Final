#include <assert.h>
#include "ccd.h"
#include "image_data.h"

#define SZ_ROW 64
#define SZ_COL 130

static unsigned rowIndex;
static unsigned colIndex;

void CcdInitialize(const char *imageFileName)
{
    (void)imageFileName;
    rowIndex = -1;
    colIndex = -1;
}

void CcdCapture(void)
{
    rowIndex = 0;
    colIndex = 0;
}

char CcdPopPixel(void)
{
    char pixel;

    assert(rowIndex < SZ_ROW);
    assert(colIndex < SZ_COL);

    pixel = image_data[rowIndex][colIndex];

    if (++colIndex == SZ_COL) {
        colIndex = 0;

        if (++rowIndex == SZ_ROW) {
            rowIndex = -1;
            colIndex = -1;
        }
    }

    return pixel;
}
