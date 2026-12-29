#include "uat.h"

#define OUTPUT_SIZE 16384

volatile signed char digcam_output[OUTPUT_SIZE];
volatile unsigned int digcam_output_count = 0;
volatile unsigned int digcam_error = 0;

void UatInitialize(const char *outputFileName)
{
    (void)outputFileName;

    digcam_output_count = 0;
    digcam_error = 0;
}

void UatSend(char d)
{
    if (digcam_output_count < OUTPUT_SIZE) {
        digcam_output[digcam_output_count] = (signed char)d;
        digcam_output_count++;
    } else {
        digcam_error = 1;
    }
}
