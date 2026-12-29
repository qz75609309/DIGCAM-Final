#include <stdint.h>
#include <platform.h>
#include "uat.h"
#include "ccd.h"
#include "ccdpp.h"
#include "codec.h"
#include "cntrl.h"

extern volatile signed char digcam_output[16384];
extern volatile unsigned int digcam_output_count;
extern volatile unsigned int digcam_error;

volatile unsigned int digcam_done = 0;
volatile unsigned int uart_done = 0;

/* Direct UART character transmission */
static void uart_putc(char c)
{
    while ((int32_t)UART0_REG(UART_REG_TXFIFO) < 0);
    UART0_REG(UART_REG_TXFIFO) = (uint8_t)c;
}

/* String transmission */
static void uart_puts(const char *s)
{
    while (*s) {
        uart_putc(*s++);
    }
}

/* Signed decimal integer transmission */
static void uart_print_int(int value)
{
    char digits[12];
    unsigned int n;
    int i = 0;

    if (value < 0) {
        uart_putc('-');
        n = 0u - (unsigned int)value;
    } else {
        n = (unsigned int)value;
    }

    do {
        digits[i++] = '0' + (n % 10);
        n /= 10;
    } while (n != 0);

    while (i > 0) {
        uart_putc(digits[--i]);
    }
}

int main(void)
{
    unsigned int i;

    /* UART initialization */
    GPIO_REG(GPIO_IOF_EN) |= IOF0_UART0_MASK;
    GPIO_REG(GPIO_IOF_SEL) &= ~IOF0_UART0_MASK;

    UART0_REG(UART_REG_DIV) = 281;
    UART0_REG(UART_REG_TXCTRL) |= UART_TXEN;

    /* Wait for UART initialization */
    for (volatile int delay = 0; delay < 10000; delay++);

    uart_puts("DIGCAM_UART_READY\r\n");

    /* DIGCAM initialization */
    UatInitialize("uat_out.txt");
    CcdInitialize("image.txt");
    CcdppInitialize();
    CodecInitialize();
    CntrlInitialize();

    /* DIGCAM processing */
    CntrlCaputreImage();
    CntrlCompressImage();
    CntrlSendImage();

    if (digcam_output_count == 16384 && digcam_error == 0) {

        digcam_done = 0x444F4E45;

        uart_puts("DIGCAM_UART_BEGIN\r\n");

        for (i = 0; i < digcam_output_count; i++) {
            uart_print_int((int)digcam_output[i]);
            uart_puts("\r\n");
        }

        uart_puts("DIGCAM_UART_END\r\n");

        uart_puts("Output count: ");
        uart_print_int((int)digcam_output_count);
        uart_puts("\r\n");

        uart_puts("Output bytes: ");
        uart_print_int((int)sizeof(digcam_output));
        uart_puts("\r\n");

        uart_puts("DIGCAM_UART_SUCCESS\r\n");

        uart_done = 1;

    } else {

        digcam_done = 0x4641494C;
        uart_puts("DIGCAM_UART_FAILED\r\n");
    }

    while (1) {
        asm volatile ("nop");
    }
}
