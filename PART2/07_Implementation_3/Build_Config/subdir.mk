################################################################################
# Automatically-generated file. Do not edit!
################################################################################

# Add inputs and outputs from these tool invocations to the build variables 
LD_SRCS += \
../src/lscript.ld 

C_SRCS += \
../src/ccd.c \
../src/ccdpp.c \
../src/cntrl.c \
../src/codec.c \
../src/main.c \
../src/uat.c 

OBJS += \
./src/ccd.o \
./src/ccdpp.o \
./src/cntrl.o \
./src/codec.o \
./src/main.o \
./src/uat.o 

C_DEPS += \
./src/ccd.d \
./src/ccdpp.d \
./src/cntrl.d \
./src/codec.d \
./src/main.d \
./src/uat.d 


# Each subdirectory must supply rules for building sources it contributes
src/%.o: ../src/%.c
	@echo 'Building file: $<'
	@echo 'Invoking: ARM v7 gcc compiler'
	arm-none-eabi-gcc -Wall -O0 -g3 -c -fmessage-length=0 -MT"$@" -mcpu=cortex-a9 -mfpu=vfpv3 -mfloat-abi=hard -fsigned-char -ID:/HWSWdesign/lab5/VitisIDE/system_wrapper_CCDPP_1/export/system_wrapper_CCDPP_1/sw/system_wrapper_CCDPP_1/standalone_ps7_cortexa9_0/bspinclude/include -MMD -MP -MF"$(@:%.o=%.d)" -MT"$(@)" -o "$@" "$<"
	@echo 'Finished building: $<'
	@echo ' '


