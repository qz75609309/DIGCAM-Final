# DIGCAM Final Project - Part 1 (NZADD)

## Project Overview

本資料夾為 Part 1 的 NZADD 自定義 RISC-V 指令實作版本，
獨立於 PART1 資料夾中的 MOD 指令版本。

## Custom Instruction: NZADD

Operation:

    rd = rs2 + ((rs1 != 0) ? 8 : 0)

Instruction format: R-type
Opcode: 0x0B
Funct3: 001
Funct7: 0000000

此指令用於 DIGCAM DCT 正規化係數查表的位址計算，
減少條件判斷及位址偏移所需的指令。

## Directory Structure

- 01_Profiling: 原始程式、軟體最佳化及效能分析
- 02_Binutils: NZADD 指令編碼與組譯器修改
- 03_Spike: Spike 指令實現與 DIGCAM 驗證
- 04_QEMU: QEMU 指令實現與 DIGCAM 驗證
- 05_FPGA: E203 RTL、Quartus 專案及板上測試程式
- 06_Verification: 反組譯、輸出結果及測試執行檔

## FPGA Implementation

Platform: T-Core / RISC-V E203

Modified RTL files:

- e203_defines.v
- e203_exu_decode.v
- e203_exu_alu_rglr.v

完成 NZADD 指令的解碼及 ALU 運算邏輯修改，
並透過 Quartus 產生 POF 檔案進行 FPGA 燒錄。

## Verification

- Spike: DIGCAM output matched reference.
- QEMU: DIGCAM output matched reference.
- FPGA: NZADD instruction tests passed through GDB.
- FPGA: DIGCAM output verified through GDB memory inspection.
- FPGA UART: Output issue remains unresolved.

## Environment

- Ubuntu / VirtualBox
- RISC-V GNU Toolchain
- Spike
- QEMU
- Quartus
- OpenOCD / GDB

本資料夾保留專題程式、修改後的關鍵原始碼及驗證資料，
不包含完整工具鏈與所有編譯相依套件。
部分原始碼仍需搭配課程提供的環境進行編譯。
