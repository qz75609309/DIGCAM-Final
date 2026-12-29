# 
# Usage: To re-create this platform project launch xsct with below options.
# xsct D:\HWSWdesign\lab5\VitisIDE\system_wrapper_CCDPP\platform.tcl
# 
# OR launch xsct and run below command.
# source D:\HWSWdesign\lab5\VitisIDE\system_wrapper_CCDPP\platform.tcl
# 
# To create the platform in a different location, modify the -out option of "platform create" command.
# -out option specifies the output directory of the platform project.

platform create -name {system_wrapper_CCDPP}\
-hw {D:\HWSWdesign\lab5\pureSW\system_wrapper_CCDPP.xsa}\
-fsbl-target {psu_cortexa53_0} -out {D:/HWSWdesign/lab5/VitisIDE}

platform write
domain create -name {standalone_ps7_cortexa9_0} -display-name {standalone_ps7_cortexa9_0} -os {standalone} -proc {ps7_cortexa9_0} -runtime {cpp} -arch {32-bit} -support-app {empty_application}
platform generate -domains 
platform active {system_wrapper_CCDPP}
domain active {zynq_fsbl}
domain active {standalone_ps7_cortexa9_0}
platform generate -quick
platform active {system_wrapper_CCDPP}
bsp reload
bsp setlib -name xilffs -ver 4.4
bsp write
bsp reload
catch {bsp regenerate}
bsp write
platform clean
platform clean
platform generate
platform clean
platform generate
platform write
