#ifndef __UTIL_H
#define __UTIL_H

#include <stdint.h>
#include <stdbool.h>


void delay_us(uint32_t val);
void delay_ms(uint32_t val);
void GPIO_Set(uint32_t gpio,uint8_t val);
uint8_t GPIO_Get(uint32_t gpio);


#endif
