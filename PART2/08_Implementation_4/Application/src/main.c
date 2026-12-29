/* All Rights Reserved - 2000 */

#include <stdio.h>

#include "xtime_l.h"

#include "uat.h"
#include "ccd.h"
#include "ccdpp.h"
#include "codec.h"
#include "cntrl.h"

/* Convert timer counts to microseconds */

static unsigned long ToUs(XTime start, XTime end)
{
    return (unsigned long)(
        ((end - start) * 1000000ULL)
        / COUNTS_PER_SECOND
    );
}

int main(void)
{
    XTime t0;
    XTime t1;
    XTime t2;
    XTime t3;

    unsigned long captureTime;
    unsigned long compressTime;
    unsigned long uartTime;
    unsigned long processingTime;
    unsigned long totalTime;


    /* Initialize DIGCAM modules */

    UatInitialize("uat_out.txt");

    CcdInitialize("image.txt");

    CcdppInitialize();

    CodecInitialize();

    CntrlInitialize();


    /* Capture + CCDPP in FPGA */

    XTime_GetTime(&t0);

    CntrlCaputreImage();

    XTime_GetTime(&t1);


    /* DCT in FPGA + Quantization in ARM */

    CntrlCompressImage();

    XTime_GetTime(&t2);


    /* UART Output */

    CntrlSendImage();

    fflush(stdout);

    XTime_GetTime(&t3);


    /* Calculate execution time */

    captureTime = ToUs(t0, t1);

    compressTime = ToUs(t1, t2);

    uartTime = ToUs(t2, t3);

    processingTime = ToUs(t0, t2);

    totalTime = ToUs(t0, t3);


    /* Performance Summary */

    printf("\n===== Implementation 4 =====\n");

    printf("Capture + CCDPP : %lu us\n",
           captureTime);

    printf("DCT + Quantization : %lu us\n",
           compressTime);

    printf("UART Output : %lu us\n",
           uartTime);

    printf("Processing Total : %lu us\n",
           processingTime);

    printf("Total with UART : %lu us\n",
           totalTime);

    printf("============================\n");


    while (1) {
    }

    return 0;
}
