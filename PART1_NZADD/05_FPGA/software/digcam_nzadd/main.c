#include "uat.h"
#include "ccd.h"
#include "ccdpp.h"
#include "codec.h"
#include "cntrl.h"

extern volatile unsigned int digcam_output_count;
extern volatile unsigned int digcam_error;

volatile unsigned int digcam_done = 0;

int main(void)
{
    UatInitialize("uat_out.txt");
    CcdInitialize("image.txt");
    CcdppInitialize();
    CodecInitialize();
    CntrlInitialize();

    CntrlCaputreImage();
    CntrlCompressImage();
    CntrlSendImage();

    if (digcam_output_count == 16384 && digcam_error == 0) {
        digcam_done = 0x444F4E45;
    } else {
        digcam_done = 0x4641494C;
    }

    while (1) {
        asm volatile ("nop");
    }
}
