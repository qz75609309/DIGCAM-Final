/*
 * Copyright (c) 1999-2000 University of California, Riverside.
 * Permission to copy is granted provided that this header remains
 * intact. This software is provided with no warranties.
 *
 * Modified for PYNQ-Z2 DCTC AXI hardware
 */

#include <stdio.h>
#include <stdint.h>

#include "xil_io.h"
#include "xparameters.h"

#include "codec.h"


/* DCTC AXI base address */

#if defined(XPAR_DCTC_0_S00_AXI_BASEADDR)

#define DCTC_BASE XPAR_DCTC_0_S00_AXI_BASEADDR

#elif defined(XPAR_DCTC_0_BASEADDR)

#define DCTC_BASE XPAR_DCTC_0_BASEADDR

#else

#error "DCTC base address not found in xparameters.h"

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


#define BLOCK_SIZE    64
#define TIMEOUT_LIMIT 1000000U


static unsigned int input_count;
static unsigned int output_count;
static unsigned int block_count;


/* DCTC error handling */

static void CodecError(const char *message,
                       uint32_t status)
{
    printf("DCTC_ERROR: %s\n", message);

    printf("Block: %u\n", block_count);

    printf("Status: 0x%08lx\n",
           (unsigned long)status);

    printf("Input count: %u\n", input_count);

    printf("Output count: %u\n", output_count);

    while (1) {
    }
}


/* Initialize DCTC hardware */

void CodecInitialize(void)
{
    uint32_t status;

    input_count  = 0;
    output_count = 0;
    block_count  = 0;

    Xil_Out32(
        DCTC_BASE + REG_CONTROL,
        CTRL_CLEAR
    );

    status = Xil_In32(
        DCTC_BASE + REG_STATUS
    );

    if (status != STAT_READY) {

        CodecError(
            "Hardware initialization failed",
            status
        );
    }
}


/* Send one input pixel to FPGA */

void CodecPushPixel(short p)
{
    uint32_t status;

    if (input_count >= BLOCK_SIZE) {

        CodecError(
            "Input buffer overflow",
            Xil_In32(DCTC_BASE + REG_STATUS)
        );
    }

    if (input_count == 0) {

        status = Xil_In32(
            DCTC_BASE + REG_STATUS
        );

        if (status != STAT_READY) {

            CodecError(
                "Hardware not ready",
                status
            );
        }
    }

    Xil_Out32(

        DCTC_BASE + REG_DATA_IN,

        (uint32_t)(uint8_t)p

    );

    input_count++;
}


/* Execute fixed-point DCT on FPGA */

void CodecDoFdct(void)
{
    uint32_t status;
    unsigned int timeout;

    status = Xil_In32(
        DCTC_BASE + REG_STATUS
    );

    /* Confirm all 64 pixels were received */

    if (input_count != BLOCK_SIZE ||
        status != 0) {

        CodecError(
            "Invalid input block",
            status
        );
    }


    /* Start DCT hardware */

    Xil_Out32(

        DCTC_BASE + REG_CONTROL,

        CTRL_START

    );


    timeout = TIMEOUT_LIMIT;


    /* Wait for DCT processing to finish */

    do {

        status = Xil_In32(
            DCTC_BASE + REG_STATUS
        );

        if (status & STAT_ERROR) {

            CodecError(
                "Hardware processing error",
                status
            );
        }

        if (status & STAT_DONE) {

            break;
        }

        timeout--;

    } while (timeout != 0);


    if (timeout == 0 ||
        status != STAT_DONE) {

        CodecError(
            "DCT processing timeout",
            status
        );
    }

    output_count = 0;
}


/* Read one signed 16-bit DCT coefficient */

short CodecPopPixel(void)
{
    uint32_t data;
    uint32_t status;

    int16_t coefficient;

    if (input_count != BLOCK_SIZE ||
        output_count >= BLOCK_SIZE) {

        CodecError(

            "Invalid output operation",

            Xil_In32(DCTC_BASE + REG_STATUS)

        );
    }


    data = Xil_In32(
        DCTC_BASE + REG_DATA_OUT
    );


    coefficient = (int16_t)(data & 0xFFFFU);

    output_count++;


    /* Check hardware state after reading one block */

    if (output_count == BLOCK_SIZE) {

        status = Xil_In32(
            DCTC_BASE + REG_STATUS
        );

        if (status != STAT_READY) {

            CodecError(
                "Invalid end-of-block status",
                status
            );
        }

        input_count = 0;

        block_count++;
    }

    return (short)coefficient;
}
