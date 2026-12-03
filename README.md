## Overview
Custom AXI-Lite slave IP that wraps an SPI Master controller.
Communicates with a PMOD ALS (ADC081S021) light sensor over SPI Mode 3.
Controlled from a bare-metal Vitis C application via serial terminal.
## Design Summary
The SPI Master module developed in Part 1 is integrated into the Vivado Block Design as a custom AXI-Lite slave IP. This allows the Zynq PS to communicate with the PMOD ALS light sensor through memory-mapped register writes and reads over the AXI-Lite interface.

## Verification And Results

## Known Issues and Limtitations
One issue encountered was in the IP packager — the Software Drivers tab must have its driver set to none. No BSP driver is needed since the IP connects directly over AXI-Lite and does not use interrupts.

## References

- ece520L_fall26_design_project_part2_spi_sensor_soc_integration.pdf
- https://digilent.com/reference/pmod/pmodals/reference-manual

- ece520L_fall26_lab5_interrupt_generator.pdf

- https://www.amd.com/en/products/adaptive-socs-and-fpgas/intellectual-property/ip-life-cycle-defns.html
