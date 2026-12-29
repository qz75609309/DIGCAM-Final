#include <stdio.h>
#include <stdlib.h>
#include "image.h"
#include "xparameters.h"
#include "xtime_l.h"

#define COUNTS_PER_USECOND  (XPAR_CPU_CORTEXA9_0_CPU_CLK_FREQ_HZ  / 2000000)

unsigned long get_usec_time()
{
    XTime time_tick;

    XTime_GetTime(&time_tick);
    return (unsigned long) (time_tick / COUNTS_PER_USECOND);
}

/* function prototypes. */
void median3x3(uint8 *image, int width, int height);
int32 compute_sad(uint8 *im1, int w1, uint8 *im2, int w2, int h2, int row, int col);
int32 match(CImage *group, CImage *face, int *posx, int *posy);

int main(int argc, char **argv)
{
    CImage group, face;
    int  width, height;
    int  posx, posy;
    int32 cost;
    unsigned long time_counter, duration;

    /* read the group picture */
    printf("\nBegin reading images... ");
    time_counter = get_usec_time();
    read_pnm_image("group.pgm", &group);
    width = group.width, height = group.height;

    /* read the 32x32 target face image */
    read_pnm_image("face.pgm", &face);
    duration = get_usec_time() - time_counter;
    printf("took %lu usecs.\n", duration);

    /* perform median filter for noise removal */
    printf("Begin median filters... ");
    time_counter = get_usec_time();
    median3x3(group.pix, width, height);
    duration = get_usec_time() - time_counter;
    printf("took %lu usecs.\n", duration);

    /* perform face-matching */
    printf("Begin face-matching... ");
    time_counter = get_usec_time();
    cost = match(&group, &face, &posx, &posy);
    duration = get_usec_time() - time_counter;
    printf("took %lu usecs.\n", duration);

    printf("The face is located at (%d, %d) with cost %ld\n",
           posx, posy, cost);

    /* free allocated memory */
    free(face.pix);
    free(group.pix);

    return 0;
}

/* ================= 以下函式實作不可缺少 ================= */

void matrix_to_array(uint8 *pix_array, uint8 *ptr, int width)
{
    int  idx, x, y;

    idx = 0;
    for (y = -1; y <= 1; y++)
    {
        for (x = -1; x <= 1; x++)
        {
            pix_array[idx++] = *(ptr+x+width*y);
        }
    }
}

void insertion_sort(uint8 *pix_array, int size)
{
    int idx, jdx;
    uint8 temp;

    for (idx = 1; idx < size; idx++)
    {
        for (jdx = idx; jdx > 0; jdx--)
        {
            if (pix_array[jdx] < pix_array[jdx-1])
            {
                /* swap */
                temp = pix_array[jdx];
                pix_array[jdx] = pix_array[jdx-1];
                pix_array[jdx-1] = temp;
            }
        }
    }
}

void median3x3(uint8 *image, int width, int height)
{
    int   row, col;
    uint8 pix_array[9], *ptr;

    for (row = 1; row < height-1; row++)
    {
        for (col = 1; col < width-1; col++)
        {
            ptr = image + row*width + col;
            matrix_to_array(pix_array, ptr, width);
            insertion_sort(pix_array, 9);
            *ptr = pix_array[4];
        }
    }
}

int32 compute_sad(uint8 *image1, int w1, uint8 *image2, int w2, int h2,
                  int row, int col)
{
    int  x, y;
    int32 sad = 0;

    /* Note: the following implementation is intentionally inefficient! */
    for (x = 0; x < w2; x++)
    {
        for (y = 0; y < h2; y++)
        {
            /* compute the sum of absolute difference */
            sad += abs(image2[y*w2+x] - image1[(row+y)*w1+(col+x)]);
        }
    }
    return sad;
}

int32 match(CImage *group, CImage *face, int *posx, int *posy)
{
    int  row, col;
    int32  sad, min_sad;

    min_sad = 256*face->width*face->height;
    for (row = 0; row < group->height-face->height; row++)
    {
        for (col = 0; col < group->width-face->width; col++)
        {
            /* trying to compute the matching cost at (col, row) */
            sad = compute_sad(group->pix, group->width,
                              face->pix, face->width, face->height,
                              row, col);

            /* if the matching cost is minimal, record it */
            if (sad <= min_sad)
            {
                min_sad = sad;
                *posx = col, *posy = row;
            }
        }
    }
    return min_sad;
}
