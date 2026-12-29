# DIGCAM Final Project - Part 2

## Platform

- PYNQ-Z2 (Zynq-7000 SoC)
- ARM Cortex-A9
- Vivado 2020.2
- Vitis 2020.2
- AXI4-Lite
- FPGA Clock: 100 MHz

## Software Implementation

- 50: PC SYSLEVEL software
- 60: Image array input and UART output
- 70: SD card input and UART output
- 80: SD card input and output

## Hardware/Software Co-design

| Implementation | Design |
|---|---|
| 1 | Pure software on ARM (project_70) |
| 2 | FPGA CCDPP + software DCT |
| 3 | FPGA CCDPP + software Q6 fixed-point DCT |
| 4 | FPGA CCDPP + FPGA DCTC |

## Performance

Unit: microseconds (us)

| Implementation | Capture + CCDPP | DCT + Quantization | Processing Total |
|---|---:|---:|---:|
| 1 | 12731 | 61219 | 73950 |
| 2 | 16349 | 61183 | 77532 |
| 3 | 16072 | 61384 | 77456 |
| 4 | 16117 | 7247 | 23364 |

UART output time is excluded from Processing Total.

Implementation 4 achieves approximately 3.17x
processing speedup compared with Implementation 1.

## Verification

- Implementation 2 matches the original SYSLEVEL reference.
- Implementations 3 and 4 match the Q6 fixed-point reference.
- Q6 results differ from the original floating-point SYSLEVEL output.
- CCDPP and DCTC AXI behavioral simulations passed.

## FPGA Resource Utilization

| Resource | Impl. 3 | Impl. 4 |
|---|---:|---:|
| LUT | 712 | 1072 |
| LUTRAM | 110 | 168 |
| FF | 828 | 911 |

Implementation 4 uses 2 DSP blocks.

## Project Files

The repository includes application source code,
custom IP, AXI testbenches, Vivado design,
XSA files, platform settings and verification data.

Implementation 1 uses the project_70 application.

The Vivado project was progressively modified.
Earlier hardware configurations are retained as XSA files.
Local project and IP repository paths may need adjustment.