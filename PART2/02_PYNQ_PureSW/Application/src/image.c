/* //////////////////////////////////////////////////////////////////// */
/*	Program	: image.c                                                   */
/*	Author	: Jeff Wang                                                 */
/*	Date	: Sep/01/2013                                               */
/*--------------------------------------------------------------------- */
/*	This is a image I/O library for Portable Any Map (PNM) images.      */
/*  The file I/O routines is for ZedBoard.                              */
/* //////////////////////////////////////////////////////////////////// */

#include "xil_cache.h"
#include "xparameters.h"
#include "xil_exception.h"
#include "FileIO/fsbl.h"
#include "FileIO/sd.h"
#include "xstatus.h"
#include "image.h"

u32 FlashReadBaseAddress = 0;   /* This is necessary for file I/O routines */

void enable_caches()
{
    Xil_DCacheEnable();
    Xil_ICacheEnable();
}

void disable_caches()
{
    Xil_DCacheDisable();
    Xil_ICacheDisable();
}

void *get_memory(char *name, int32 size)
{
    void *p;

    if ((p = malloc(size)) == NULL)
    {
        printf("get_memory: No memory for '%s'!\n", name);
        exit(1);
    }
    return p;
}

int read_pnm_image(const char *filename, CImage * image)
{
    uint8 buf[32], temp[20];
    int n, idx, max_level, image_line;
    int ii = 0, size;

    /* We must disable cache or the SD card won't work. */
    disable_caches();

    InitSD(filename);
    SDAccess(0, (u32) buf, 4);

    /* read PGM headers */
    buf[2] = '\0';
    if (!strncmp((char *) buf, "P5", 2))
    {
        image->depth = 8;
    }
    else if (!strncmp((char *) buf, "P6", 2))
    {
        image->depth = 24;
    }
    else
    {
        fprintf(stderr, "read_pnm_image: unsupported image file.\n");
        return 0;
    }

    if (!strncmp((char *) filename, "group.pgm", 9))
    {
        SDAccess(2, (u32) temp, 13);
    }
    else
    {
        SDAccess(2, (u32) temp, 11);
    }

    /* read width, height, and max level */
    max_level = 65536;
    for (idx = 0; idx < 4; idx++)
    {
        n = 0;
        while (1)
        {
            ii++;
            buf[n] = temp[ii - 1];

            if (buf[n] == 0x0a || buf[n] == ' ' ||
                buf[n] == 0x0d || buf[n] == 0x09)
            {
                buf[n] = '\0';
                switch (idx)
                {
                case 0:        /* trailing white space to "P5" */
                    break;
                case 1:        /* width */
                    image->width = atoi((char *) buf);
                    break;
                case 2:        /* height */
                    image->height = atoi((char *) buf);
                    break;
                case 3:        /* max level */
                    max_level = atoi((char *) buf);
                    break;
                }
                n = 0;
                break;
            }
            else
            {
                n++;
            }
        }
    }

    if (max_level > 255)
    {
        printf("read_pnm_image: pixel depth per channel > 8.\n");
        return 0;
    }

    /* read the image */
    int j = 2 + ii;

    image_line = image->width * image->depth / 8;
    size = image->height*image_line;
    image->pix = get_memory("image->pix", size);
    SDAccess(j, (u32) image->pix, size);

    ReleaseSD();

    /* We can now enable cache again. */
    enable_caches();
    return 1;
}
