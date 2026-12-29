/* All Rights Reserved - 2000 */

#include <stdio.h>
#include <assert.h>
#include "xtime_l.h"

#include "uat.h"
#include "ccd.h"
#include "ccdpp.h"
#include "codec.h"
#include "cntrl.h"

static unsigned long elapsed_us(XTime start, XTime end)
{
    return (unsigned long)(
        (end - start) * 1000000ULL / COUNTS_PER_SECOND
    );
}

int main(void)
{
    XTime t0, t1, t2, t3;

    /* Initialize the models */
    UatInitialize("uat_out.txt");
    CcdInitialize("0:/image.txt");
    CcdppInitialize();
    CodecInitialize();
    CntrlInitialize();

    /* Capture and CCDPP */
    XTime_GetTime(&t0);

    CntrlCaputreImage();

    XTime_GetTime(&t1);

    /* DCT and quantization */
    CntrlCompressImage();

    XTime_GetTime(&t2);

    /* UART output */
    CntrlSendImage();
    fflush(stdout);

    XTime_GetTime(&t3);

    /* Performance summary */
    printf("\r\n");
    printf("===== Implementation 2 =====\r\n");

    printf("Capture + CCDPP : %lu us\r\n",
           elapsed_us(t0, t1));

    printf("DCT + Quantization : %lu us\r\n",
           elapsed_us(t1, t2));

    printf("UART Output : %lu us\r\n",
           elapsed_us(t2, t3));

    printf("Processing Total : %lu us\r\n",
           elapsed_us(t0, t2));

    printf("Total with UART : %lu us\r\n",
           elapsed_us(t0, t3));

    printf("============================\r\n");

    return 0;
}
