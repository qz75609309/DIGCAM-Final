# QEMU RISC-V MOD 自訂指令實作

## 一、專題目的
本專題修改 QEMU RISC-V 模擬器，加入 MOD 自訂指令的解碼與轉換功能。

## 二、修改檔案
1. insn32.decode：新增 MOD 指令解碼規則。
2. trans_rvi.c.inc：修改 RISC-V 指令轉換相關內容。
3. trans_rvm.c.inc：修改乘除運算類指令轉換內容。

## 三、實作功能
讓 QEMU 能夠辨識並執行新增的 MOD 自訂指令。

## 四、實作平台
QEMU RISC-V 模擬器。

