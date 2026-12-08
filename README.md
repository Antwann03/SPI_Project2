## Overview
Custom AXI-Lite slave IP that wraps an SPI Master controller.
Communicates with a PMOD ALS (ADC081S021) light sensor over SPI Mode 3.
Controlled from a bare-metal Vitis C application via serial terminal.
## Design Summary
The SPI Master module developed in Part 1 is integrated into the Vivado Block Design as a custom AXI-Lite slave IP. This allows the Zynq PS to communicate with the PMOD ALS light sensor through memory-mapped register writes and reads over the AXI-Lite interface.

## Verification And Results

#### Figure 1: BlockDesign RTL 
![Block kDesign](screenshots/UpdatedBlockDesignSPI_Project2_aaj.png)

#### Figure 2: Hardware Demo Serial Terminal Startup and SPI Enable

![Vitis 2](screenshots/Vitis_ss_1.png)

#### Figure 3: Hardware Demo CLK_DIV Input Validation

![Vitis 3](screenshots/Vitis_ss_2.png)

#### Figure 4: Hardware Demo Burst Read Completion, Menu Reprint, and Software Reset

![Vitis 4](screenshots/Vitis_ss_3.png)



#### Figure 5: Hardware Demo — Live Light Sensor Readings (Ambient and Bright Light)
![Vitis 5](screenshots/Vitis_ReadingLightTerminal.png)
 
#### Figure 6: Hardware Demo — Live Light Sensor Readings (Covered Sensor = 0)
![Vitis 6](screenshots/Vitis_ReadingLightTerminalPt2.png)
 

## Known Issues and Limtitations
One issue encountered was in the IP packager — the Software Drivers tab must have its driver set to none. No BSP driver is needed since the IP connects directly over AXI-Lite and does not use interrupts.

During integration, the SPI ports (sclk, cs_n, mosi, miso) were not visible in the Vivado block design after packaging. The root cause was that the IP packager does not automatically register custom ports added to the HDL after initial packaging they must be manually added to the <spirit:ports> section of component.xml. Errors introduced during manual XML editing (duplicate closing tags, missing </spirit:ports>, typos) required careful correction before the ports appeared on the IP block.

For simulation, the IP HDL files from the IP repository `ip_repo/spi_controller_aaj_1_0/hdl/` must be explicitly added to the sim fileset, and BD output products must be generated via generate_target all [get_files spi_project2_bd_aaj.bd] before elaboration succeeds. The default simulation runtime of 1000ns is insufficient for a 16-bit SPI transfer at CLK_DIV=6 at least 100µs is needed for the BUSY flag to clear.

The `spi_master` module (and its four submodules: `spi_clk_div`, `spi_cs_ctrl`, `spi_shift_reg`, `spi_fsm`) must be manually added to the IP's `hdl/` folder and registered in the IP Packager File Groups under Synthesis. Without this step, Vivado synthesizes `spi_master` as an empty black box, causing CS_N to never toggle and RX to always read 0x0000.

## References

- ece520L_fall26_design_project_part2_spi_sensor_soc_integration.pdf
- https://digilent.com/reference/pmod/pmodals/reference-manual

- ece520L_fall26_lab5_interrupt_generator.pdf

- https://www.amd.com/en/products/adaptive-socs-and-fpgas/intellectual-property/ip-life-cycle-defns.html
