# Usage with Vitis IDE:
# In Vitis IDE create a Single Application Debug launch configuration,
# change the debug type to 'Attach to running target' and provide this 
# tcl script in 'Execute Script' option.
# Path of this script: D:\HWSWdesign\lab5\VitisIDE\DIGCAM_Impl3_system\_ide\scripts\debugger_digcam_impl3-default.tcl
# 
# 
# Usage with xsct:
# To debug using xsct, launch xsct and run below command
# source D:\HWSWdesign\lab5\VitisIDE\DIGCAM_Impl3_system\_ide\scripts\debugger_digcam_impl3-default.tcl
# 
connect -url tcp:127.0.0.1:3121
targets -set -nocase -filter {name =~"APU*"}
rst -system
after 3000
targets -set -filter {jtag_cable_name =~ "Xilinx TUL 1234-tulA" && level==0 && jtag_device_ctx=="jsn-TUL-1234-tulA-23727093-0"}
fpga -file D:/HWSWdesign/lab5/VitisIDE/DIGCAM_Impl3/_ide/bitstream/system_wrapper_CCDPP.bit
targets -set -nocase -filter {name =~"APU*"}
loadhw -hw D:/HWSWdesign/lab5/VitisIDE/system_wrapper_CCDPP_1/export/system_wrapper_CCDPP_1/hw/system_wrapper_CCDPP.xsa -mem-ranges [list {0x40000000 0xbfffffff}] -regs
configparams force-mem-access 1
targets -set -nocase -filter {name =~"APU*"}
source D:/HWSWdesign/lab5/VitisIDE/DIGCAM_Impl3/_ide/psinit/ps7_init.tcl
ps7_init
ps7_post_config
targets -set -nocase -filter {name =~ "*A9*#0"}
dow D:/HWSWdesign/lab5/VitisIDE/DIGCAM_Impl3/Debug/DIGCAM_Impl3.elf
configparams force-mem-access 0
targets -set -nocase -filter {name =~ "*A9*#0"}
con
