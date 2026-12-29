/* All Rights Reserved - 2000 */

#include <stdio.h>
#include <stdint.h>
#include "xparameters.h"
#include "xil_io.h"
#include "ccd.h"
#include "ccdpp.h"

#define SZ_ROW 64
#define SZ_COL 128

/* CCDPP hardware base address */
#if defined(XPAR_CCDPP_0_S00_AXI_BASEADDR)
#define CCDPP_BASE XPAR_CCDPP_0_S00_AXI_BASEADDR
#elif defined(XPAR_CCDPP_0_BASEADDR)
#define CCDPP_BASE XPAR_CCDPP_0_BASEADDR
#else
#error "CCDPP base address not found in xparameters.h"
#endif

/* AXI register offsets */
#define REG_CONTROL  0x00
#define REG_STATUS   0x04
#define REG_DATA_IN  0x08
#define REG_DATA_OUT 0x0C

/* Control bits */
#define CTRL_START 0x01
#define CTRL_CLEAR 0x02

/* Status bits */
#define STAT_BUSY  0x01
#define STAT_DONE  0x02
#define STAT_READY 0x04
#define STAT_ERROR 0x08

#define TIMEOUT_LIMIT 1000000U

static signed char buffer[SZ_ROW][SZ_COL];
static unsigned int pixelIndex;

/* Hardware error handling */
static void CcdppError(unsigned int row, uint32_t status)
{
    printf("CCDPP_ERROR: row=%u status=0x%08lx\r\n",
           row, (unsigned long)status);

    while (1) {
    }
}

/* Initialize CCDPP */
void CcdppInitialize(void)
{
    Xil_Out32(CCDPP_BASE + REG_CONTROL, CTRL_CLEAR);

    pixelIndex = SZ_ROW * SZ_COL;
}

/* Capture and process the image */
void CcdppCapture(void)
{
    unsigned int row;
    unsigned int col;
    unsigned int timeout;

    uint32_t status;
    uint32_t data;

    CcdCapture();

    Xil_Out32(CCDPP_BASE + REG_CONTROL, CTRL_CLEAR);

    for (row = 0; row < SZ_ROW; row++) {

        /* Confirm CCDPP is ready for a new row */
        status = Xil_In32(CCDPP_BASE + REG_STATUS);

        if (status != STAT_READY) {
            CcdppError(row, status);
        }

        /* Send 128 image pixels + 2 bias pixels */
        for (col = 0; col < SZ_COL + 2; col++) {

            data = (uint8_t)CcdPopPixel();

            Xil_Out32(CCDPP_BASE + REG_DATA_IN, data);
        }

        /* Confirm all 130 pixels were received */
        status = Xil_In32(CCDPP_BASE + REG_STATUS);

        if (status != 0) {
            CcdppError(row, status);
        }

        /* Start hardware processing */
        Xil_Out32(CCDPP_BASE + REG_CONTROL, CTRL_START);

        timeout = TIMEOUT_LIMIT;

        /* Wait for CCDPP processing to finish */
        do {
            status = Xil_In32(CCDPP_BASE + REG_STATUS);

            if (status & STAT_ERROR) {
                CcdppError(row, status);
            }

            if (status & STAT_DONE) {
                break;
            }

            timeout--;

        } while (timeout != 0);

        if (timeout == 0 || status != STAT_DONE) {
            CcdppError(row, status);
        }

        /* Read 128 corrected pixels from FPGA */
        for (col = 0; col < SZ_COL; col++) {

            data = Xil_In32(CCDPP_BASE + REG_DATA_OUT);
            data &= 0xFFU;

            /* Restore signed 8-bit pixel */
            if (data >= 128U) {
                buffer[row][col] =
                    (signed char)((int)data - 256);
            } else {
                buffer[row][col] = (signed char)data;
            }
        }

        /* Confirm CCDPP is ready for the next row */
        status = Xil_In32(CCDPP_BASE + REG_STATUS);

        if (status != STAT_READY) {
            CcdppError(row, status);
        }
    }

    pixelIndex = 0;
}

/* Return processed pixels to the original controller */
char CcdppPopPixel(void)
{
    unsigned int row;
    unsigned int col;

    if (pixelIndex >= SZ_ROW * SZ_COL) {
        CcdppError(SZ_ROW, 0xFFFFFFFFU);
    }

    row = pixelIndex / SZ_COL;
    col = pixelIndex % SZ_COL;

    pixelIndex++;

    return (char)buffer[row][col];
}
