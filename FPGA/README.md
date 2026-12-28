# E203 RISC-V MOD 自訂指令硬體實作

## 一、專題目的
本專題以 T-Head E203 RISC-V 處理器為基礎，加入 MOD 自訂指令的硬體解碼與運算功能。

## 二、指令格式
- 指令名稱：MOD
- 指令類型：R-type
- Opcode：0x0B
- funct3：000
- funct7：0000001

## 三、主要修改檔案
- rtl/core/e203_exu_decode.v：新增 MOD 指令解碼，並將運算交由既有 REMU 運算路徑處理。
- config.v：處理器功能設定。
- T_CORE.qsf：Quartus 專案設定。

## 四、運算功能
MOD 執行無號整數取餘數運算：
結果 = RS1 % RS2

## 五、開發環境
- T-Head E203 RISC-V
- Verilog HDL
- Intel Quartus Prime 18.1

