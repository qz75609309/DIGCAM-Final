#include <assert.h>
#include <string.h>
#include "ccd.h"
#include "image_data.h"

#define SZ_ROW 64
#define SZ_COL (128 + 2)

static char buffer[SZ_ROW][SZ_COL];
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
    memcpy(buffer, image_data, sizeof(buffer));

    rowIndex = 0;
    colIndex = 0;
}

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
