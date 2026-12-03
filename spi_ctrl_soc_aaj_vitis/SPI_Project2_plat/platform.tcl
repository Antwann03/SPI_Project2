# 
# Usage: To re-create this platform project launch xsct with below options.
# xsct C:\Xilinx\ECE520\SPI_project2_soc_aaj\SPI_Project2_vitis\SPI_Project2_plat\platform.tcl
# 
# OR launch xsct and run below command.
# source C:\Xilinx\ECE520\SPI_project2_soc_aaj\SPI_Project2_vitis\SPI_Project2_plat\platform.tcl
# 
# To create the platform in a different location, modify the -out option of "platform create" command.
# -out option specifies the output directory of the platform project.

platform create -name {SPI_Project2_plat}\
-hw {C:\Xilinx\ECE520\SPI_project2_soc_aaj\spi_project2_bd_aaj_wrapper.xsa}\
-proc {ps7_cortexa9_0} -os {standalone} -out {C:/Xilinx/ECE520/SPI_project2_soc_aaj/SPI_Project2_vitis}

platform write
platform generate -domains 
platform active {SPI_Project2_plat}
domain active {zynq_fsbl}
bsp reload
bsp reload
domain active {standalone_domain}
bsp reload
bsp setdriver -ip spi_controller_aaj_0 -driver none -ver {}
bsp write
bsp reload
catch {bsp regenerate}
domain active {zynq_fsbl}
bsp setdriver -ip spi_controller_aaj_0 -driver none -ver {}
bsp write
bsp reload
catch {bsp regenerate}
platform generate
platform config -updatehw {C:/Xilinx/ECE520/SPI_project2_soc_aaj/spi_project2_bd_aaj_wrapper.xsa}
platform generate -domains 
platform config -updatehw {C:/Xilinx/ECE520/SPI_project2_soc_aaj/spi_project2_bd_aaj_wrapper.xsa}
platform generate -domains 
