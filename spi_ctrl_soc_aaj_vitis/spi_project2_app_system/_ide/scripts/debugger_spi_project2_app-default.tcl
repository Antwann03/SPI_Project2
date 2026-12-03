# Usage with Vitis IDE:
# In Vitis IDE create a Single Application Debug launch configuration,
# change the debug type to 'Attach to running target' and provide this 
# tcl script in 'Execute Script' option.
# Path of this script: C:\Xilinx\ECE520\SPI_project2_soc_aaj\SPI_Project2_vitis\spi_project2_app_system\_ide\scripts\debugger_spi_project2_app-default.tcl
# 
# 
# Usage with xsct:
# To debug using xsct, launch xsct and run below command
# source C:\Xilinx\ECE520\SPI_project2_soc_aaj\SPI_Project2_vitis\spi_project2_app_system\_ide\scripts\debugger_spi_project2_app-default.tcl
# 
connect -url tcp:127.0.0.1:3121
targets -set -nocase -filter {name =~"APU*"}
rst -system
after 3000
targets -set -filter {jtag_cable_name =~ "Digilent Zybo Z7 210351C0B74EA" && level==0 && jtag_device_ctx=="jsn-Zybo Z7-210351C0B74EA-13722093-0"}
fpga -file C:/Xilinx/ECE520/SPI_project2_soc_aaj/SPI_Project2_vitis/spi_project2_app/_ide/bitstream/spi_project2_bd_aaj_wrapper.bit
targets -set -nocase -filter {name =~"APU*"}
loadhw -hw C:/Xilinx/ECE520/SPI_project2_soc_aaj/SPI_Project2_vitis/SPI_Project2_plat/export/SPI_Project2_plat/hw/spi_project2_bd_aaj_wrapper.xsa -mem-ranges [list {0x40000000 0xbfffffff}] -regs
configparams force-mem-access 1
targets -set -nocase -filter {name =~"APU*"}
source C:/Xilinx/ECE520/SPI_project2_soc_aaj/SPI_Project2_vitis/spi_project2_app/_ide/psinit/ps7_init.tcl
ps7_init
ps7_post_config
targets -set -nocase -filter {name =~ "*A9*#0"}
dow C:/Xilinx/ECE520/SPI_project2_soc_aaj/SPI_Project2_vitis/spi_project2_app/Debug/spi_project2_app.elf
configparams force-mem-access 0
targets -set -nocase -filter {name =~ "*A9*#0"}
con
