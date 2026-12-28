# Spike RISC-V MOD 自訂指令實作

## 一、專題目的
本專題以 RISC-V Spike 指令集模擬器為基礎，新增 MOD 自訂指令，實作無號整數取餘數運算。

## 二、指令格式
- 指令名稱：MOD
- 指令類型：R-type
- Opcode：0x0B
- funct3：000
- funct7：0000001

## 三、修改檔案
1. disasm/disasm.cc：新增指令反組譯辨識。
2. riscv/encoding.h：新增指令編碼定義。
3. riscv/riscv.mk.in：加入指令實作檔案編譯設定。
4. riscv/insns/mod.h：實作 MOD 指令。
5. riscv/insns/curl.h：實作 CURL 指令。

## 四、運算功能
MOD 指令執行 RS1 % RS2，計算無號整數的餘數。

## 五、實作平台
RISC-V Spike ISA Simulator。
