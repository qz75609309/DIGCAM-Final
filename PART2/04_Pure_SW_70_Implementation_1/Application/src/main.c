/* All Rights Reserved - 2000 */

#include <stdio.h>
#include <assert.h>
#include "uat.h"
#include "ccd.h"
#include "ccdpp.h"
#include "codec.h"
#include "cntrl.h"
#include "xtime_l.h"

static unsigned long long time_us(XTime start, XTime end)
{
    return (unsigned long long)
        ((end - start) * 1000000ULL / COUNTS_PER_SECOND);
}

int main(int argc, char *argv[])
{
    char *uatOutputFileName = argc > 2 ? argv[2] : "uat_out.txt";
    char *imageFileName = argc > 3 ? argv[3] : "image.txt";

    XTime t0, t1, t2, t3;

    /* Initialize the models */
    UatInitialize(uatOutputFileName);
    CcdInitialize(imageFileName);
    CcdppInitialize();
    CodecInitialize();
    CntrlInitialize();

    /* Capture + CCDPP */
    XTime_GetTime(&t0);

    CntrlCaputreImage();

    XTime_GetTime(&t1);

    /* DCT + Quantization */
    CntrlCompressImage();

    XTime_GetTime(&t2);

    /* UART Output */
    CntrlSendImage();

    XTime_GetTime(&t3);

    /* Performance Summary */
    printf("\r\n");
    printf("===== Implementation 1 =====\r\n");

    printf("Capture + CCDPP : %llu us\r\n",
           time_us(t0, t1));

    printf("DCT + Quantization : %llu us\r\n",
           time_us(t1, t2));

    printf("UART Output : %llu us\r\n",
           time_us(t2, t3));

    printf("Processing Total : %llu us\r\n",
           time_us(t0, t2));

    printf("Total with UART : %llu us\r\n",
           time_us(t0, t3));

    printf("============================\r\n");

    return 0;
}
