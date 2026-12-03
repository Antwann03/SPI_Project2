/******************************************************************************
*
* Copyright (C) 2009 - 2014 Xilinx, Inc.  All rights reserved.
*
* Permission is hereby granted, free of charge, to any person obtaining a copy
* of this software and associated documentation files (the "Software"), to deal
* in the Software without restriction, including without limitation the rights
* to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
* copies of the Software, and to permit persons to whom the Software is
* furnished to do so, subject to the following conditions:
*
* The above copyright notice and this permission notice shall be included in
* all copies or substantial portions of the Software.
*
* Use of the Software is limited solely to applications:
* (a) running on a Xilinx device, or
* (b) that interact with a Xilinx device through a bus or interconnect.
*
* THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
* IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
* FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL
* XILINX  BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER LIABILITY,
* WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM, OUT OF
* OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE
* SOFTWARE.
*
* Except as contained in this notice, the name of the Xilinx shall not be used
* in advertising or otherwise to promote the sale, use or other dealings in
* this Software without prior written authorization from Xilinx.
*
******************************************************************************/

/*
 Name: Antonio Anzora Jr

 Project Name: SPI Project 2

 Design Summary: Interaction with ALS by having certain commands to follow
 up with.
 */

#include <stdio.h>
#include "platform.h"
#include "xil_printf.h"
//32 bit wide
#include "xil_io.h"
#include "sleep.h"
//Given from Task
#define SPI_CTRL_BASE 0x43C00000
#define FPGA_REV_REG 0x00
#define SW_RST_REG 0x04
#define SPI_CTRL_REG 0x08
#define SPI_STATUS_REG 0x0C
#define SPI_TX_REG 0x10
#define SPI_RX_REG 0x14
#define SPI_CLK_DIV_REG 0x18

#define RD(off)       Xil_In32(SPI_CTRL_BASE + (off))
#define WR(off, val)  Xil_Out32(SPI_CTRL_BASE + (off), (val))

int main() {
    init_platform();
    xil_printf("FPGA_REV = 0x%08X\r\n", RD(FPGA_REV_REG));

    while (1) {
        xil_printf("\r\n> ");
        char c = getchar();
        xil_printf("%c\r\n", c);

        switch (c) {

        case '1': {
            // Single SPI read — use current SPI_EN, do not force it
            if (!(RD(SPI_CTRL_REG) & 0x2)) {
                xil_printf("SPI_EN is 0. Enable SPI first (press 2).\r\n");
                break;
            }
            WR(SPI_TX_REG, 0x0000);
            WR(SPI_CTRL_REG, RD(SPI_CTRL_REG) | 0x1);  // set START

            int timeout = 100000;
            while ((RD(SPI_STATUS_REG) & 0x1) && --timeout);

            if (timeout == 0) {
                xil_printf("Timeout.\r\n");
            } else {
                unsigned int rx = RD(SPI_RX_REG) & 0xFFFF;
                unsigned int lux = (rx >> 4) & 0xFF;
                xil_printf("RX = 0x%04X  Light = %d/255\r\n", rx, lux);
            }
            break;
        }

        case '2':
            WR(SPI_CTRL_REG, RD(SPI_CTRL_REG) | 0x2);
            xil_printf("SPI enabled.\r\n");
            break;

        case '3':
            WR(SPI_CTRL_REG, RD(SPI_CTRL_REG) & ~0x2);
            xil_printf("SPI disabled.\r\n");
            break;

        case '4':
            xil_printf("FPGA_REV    = 0x%08X\r\n", RD(FPGA_REV_REG));
            xil_printf("SW_RST      = 0x%08X\r\n", RD(SW_RST_REG));
            xil_printf("SPI_CTRL    = 0x%08X\r\n", RD(SPI_CTRL_REG));
            xil_printf("SPI_STATUS  = 0x%08X\r\n", RD(SPI_STATUS_REG));
            xil_printf("SPI_TX      = 0x%08X\r\n", RD(SPI_TX_REG));
            xil_printf("SPI_RX      = 0x%08X\r\n", RD(SPI_RX_REG));
            xil_printf("CLK_DIV     = 0x%08X\r\n", RD(SPI_CLK_DIV_REG));
            xil_printf("Light level = %d/255\r\n", (RD(SPI_RX_REG) >> 4) & 0xFF);
            break;

        case '5': {
            xil_printf("Enter CLK_DIV (hex, 06-18): 0x");
            unsigned int val = 0;
            scanf("%x", &val);
            if (val < 0x06 || val > 0x18) {
                xil_printf("\r\nInvalid. Must be 0x06 to 0x18.\r\n");
                break;
            }
            WR(SPI_CLK_DIV_REG, val);
            unsigned int rb = RD(SPI_CLK_DIV_REG) & 0xFF;
            unsigned int sclk = 50000000 / (2 * (rb + 1));
            xil_printf("\r\nCLK_DIV = 0x%02X  SCLK = %d Hz\r\n", rb, sclk);
            break;
        }

        case '6': {
            if (!(RD(SPI_CTRL_REG) & 0x2)) {
                xil_printf("SPI_EN is 0. Enable SPI first (press 2).\r\n");
                break;
            }
            unsigned int mn = 255, mx = 0, sum = 0;
            int i;
            for (i = 0; i < 16; i++) {
                WR(SPI_TX_REG, 0x0000);
                WR(SPI_CTRL_REG, RD(SPI_CTRL_REG) | 0x1);

                int timeout = 100000;
                while ((RD(SPI_STATUS_REG) & 0x1) && --timeout);

                if (timeout == 0) { xil_printf("[%d] Timeout\r\n", i+1); continue; }

                unsigned int lux = (RD(SPI_RX_REG) >> 4) & 0xFF;
                xil_printf("[%d] Light = %d\r\n", i+1, lux);
                if (lux < mn) mn = lux;
                if (lux > mx) mx = lux;
                sum += lux;
            }
            xil_printf("Min=%d  Avg=%d  Max=%d\r\n", mn, sum/16, mx);
            break;
        }

        case 'h':
            xil_printf("\r\n--- SPI Controller Menu - Antonio Anzora Jr\r\n");
            xil_printf("=====SPI Project 2 Menu====\r\n");
            xil_printf("1: Single SPI read\r\n");
            xil_printf("2: Enable SPI\r\n");
            xil_printf("3: Disable SPI\r\n");
            xil_printf("4: Read all registers\r\n");
            xil_printf("5: Set CLK_DIV\r\n");
            xil_printf("6: 16-sample burst (min/avg/max)\r\n");
            xil_printf("h: Show menu\r\n");
            xil_printf("r: Software reset\r\n");
            xil_printf("------------------------------------------------\r\n");
            break;

        case 'r':
            WR(SW_RST_REG, 0x1);
            xil_printf("Software reset.\r\n");
            break;

        default:
            xil_printf("Unknown. Press h for menu.\r\n");
            break;
        }
    }

    cleanup_platform();
    return 0;
}
