/* All Rights Reserved - 2000 */

#include <stdio.h>
#include <stdint.h>
#include "xil_io.h"
#include "xparameters.h"

#include "ccd.h"
#include "ccdpp.h"

#define SZ_ROW 64
#define SZ_COL 128

/* CCDPP AXI base address */
#if defined(XPAR_CCDPP_0_S00_AXI_BASEADDR)

#define CCDPP_BASE XPAR_CCDPP_0_S00_AXI_BASEADDR

#elif defined(XPAR_CCDPP_0_BASEADDR)

#define CCDPP_BASE XPAR_CCDPP_0_BASEADDR

#else

#error "CCDPP base address not found in xparameters.h"

#endif

/* Register offsets */
#define REG_CONTROL   0x00
#define REG_STATUS    0x04
#define REG_DATA_IN   0x08
#define REG_DATA_OUT  0x0C

/* CONTROL register */
#define CTRL_START    0x01
#define CTRL_CLEAR    0x02

/* STATUS register */
#define STAT_BUSY     0x01
#define STAT_DONE     0x02
#define STAT_READY    0x04
#define STAT_ERROR    0x08

#define TIMEOUT_LIMIT 1000000U

static signed char buffer[SZ_ROW][SZ_COL];

static unsigned int pixelIndex;

/* CCDPP error handling */
static void CcdppError(unsigned int row,
                       uint32_t status)
{
    printf("CCDPP_ERROR: row=%u status=0x%08lx\n",
           row,
           (unsigned long)status);

    while (1) {
    }
}

/* Initialize CCDPP hardware */
void CcdppInitialize(void)
{
    uint32_t status;

    Xil_Out32(CCDPP_BASE + REG_CONTROL,
              CTRL_CLEAR);

    status = Xil_In32(CCDPP_BASE + REG_STATUS);

    if (status != STAT_READY) {
        CcdppError(0, status);
    }

    pixelIndex = SZ_ROW * SZ_COL;
}

/* Capture and process image using FPGA */
void CcdppCapture(void)
{
    unsigned int row;
    unsigned int col;

    uint32_t data;
    uint32_t status;
    unsigned int timeout;

    CcdCapture();

    Xil_Out32(CCDPP_BASE + REG_CONTROL,
              CTRL_CLEAR);

    for (row = 0; row < SZ_ROW; row++) {

        /* Check hardware is ready */
        status = Xil_In32(CCDPP_BASE + REG_STATUS);

        if (status != STAT_READY) {
            CcdppError(row, status);
        }

        /* Send 128 image pixels + 2 bias pixels */
        for (col = 0; col < SZ_COL + 2; col++) {

            data = (uint8_t)CcdPopPixel();

            Xil_Out32(CCDPP_BASE + REG_DATA_IN,
                      data);
        }

        /* Confirm all 130 pixels were received */
        status = Xil_In32(CCDPP_BASE + REG_STATUS);

        if (status != 0) {
            CcdppError(row, status);
        }

        /* Start hardware processing */
        Xil_Out32(CCDPP_BASE + REG_CONTROL,
                  CTRL_START);

        timeout = TIMEOUT_LIMIT;

        /* Wait for hardware processing to finish */
        do {

            status = Xil_In32(
                CCDPP_BASE + REG_STATUS
            );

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

        /* Read 128 corrected pixels */
        for (col = 0; col < SZ_COL; col++) {

            data = Xil_In32(
                CCDPP_BASE + REG_DATA_OUT
            );

            data &= 0xFFU;

            buffer[row][col] = (signed char)data;
        }

        /* Check hardware returned to ready state */
        status = Xil_In32(CCDPP_BASE + REG_STATUS);

        if (status != STAT_READY) {
            CcdppError(row, status);
        }
    }

    pixelIndex = 0;
}

/* Return one corrected pixel */
char CcdppPopPixel(void)
{
    char pixel;

    if (pixelIndex >= SZ_ROW * SZ_COL) {
        CcdppError(SZ_ROW, STAT_ERROR);
    }

    pixel = buffer[pixelIndex / SZ_COL]
                  [pixelIndex % SZ_COL];

    pixelIndex++;

    return pixel;
}
