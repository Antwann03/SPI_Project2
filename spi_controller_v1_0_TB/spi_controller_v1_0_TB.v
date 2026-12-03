`timescale 1ns / 1ps


module spi_controller_v1_0_TB(

    );
    // AXI-Lite clock and reset
    reg  aclk  = 0;
    reg  aresetn = 0;

    // AXI-Lite Write Address
    reg  [31:0] awaddr  = 0;
    reg         awvalid = 0;
    wire        awready;

    // AXI-Lite Write Data
    reg  [31:0] wdata  = 0;
    reg  [3:0]  wstrb  = 4'hF;
    reg         wvalid = 0;
    wire        wready;

    // AXI-Lite Write Response
    wire [1:0]  bresp;
    wire        bvalid;
    reg         bready = 1;

    // AXI-Lite Read Address
    reg  [31:0] araddr  = 0;
    reg         arvalid = 0;
    wire        arready;

    // AXI-Lite Read Data
    wire [31:0] rdata;
    wire [1:0]  rresp;
    wire        rvalid;
    reg         rready = 1;

    // SPI ports
    wire sclk;
    wire cs_n;
    wire mosi;
    reg  miso = 0;

    // Known MISO pattern: 0xA5 in bits [11:4] = 0x0A50 as 16-bit word
    // ADC081S021 returns: 4 leading zeros, 8-bit data, 4 trailing zeros
    // We'll send 0b0000_1010_0101_0000 = 0x0A50
    reg [15:0] miso_pattern = 16'hA500;
    integer    miso_bit_idx = 15;

    // Clock: 100 MHz
    always #5 aclk = ~aclk;

    // Drive MISO on falling edge of SCLK (Mode 3: sample on rising)
    always @(negedge sclk) begin
        miso <= miso_pattern[miso_bit_idx];
        if (miso_bit_idx > 0)
            miso_bit_idx <= miso_bit_idx - 1;
        else
            miso_bit_idx <= 15;
    end

    // DUT instantiation
    spi_controller_aaj_v1_0 DUT (
        .s00_axi_aclk    (aclk),
        .s00_axi_aresetn (aresetn),
        .s00_axi_awaddr  (awaddr),
        .s00_axi_awprot  (3'b000),
        .s00_axi_awvalid (awvalid),
        .s00_axi_awready (awready),
        .s00_axi_wdata   (wdata),
        .s00_axi_wstrb   (wstrb),
        .s00_axi_wvalid  (wvalid),
        .s00_axi_wready  (wready),
        .s00_axi_bresp   (bresp),
        .s00_axi_bvalid  (bvalid),
        .s00_axi_bready  (bready),
        .s00_axi_araddr  (araddr),
        .s00_axi_arprot  (3'b000),
        .s00_axi_arvalid (arvalid),
        .s00_axi_arready (arready),
        .s00_axi_rdata   (rdata),
        .s00_axi_rresp   (rresp),
        .s00_axi_rvalid  (rvalid),
        .s00_axi_rready  (rready),
        .sclk  (sclk),
        .cs_n  (cs_n),
        .mosi  (mosi),
        .miso  (miso)
    );

    // AXI-Lite write task
    task axi_write;
        input [31:0] addr;
        input [31:0] data;
        begin
            @(posedge aclk);
            awaddr  <= addr;
            awvalid <= 1;
            wdata   <= data;
            wvalid  <= 1;
            @(posedge aclk);
            while (!awready || !wready) @(posedge aclk);
            awvalid <= 0;
            wvalid  <= 0;
            @(posedge aclk);
        end
    endtask

    // AXI-Lite read task
    task axi_read;
        input  [31:0] addr;
        output [31:0] data;
        begin
            @(posedge aclk);
            araddr  <= addr;
            arvalid <= 1;
            @(posedge aclk);
            while (!arready) @(posedge aclk);
            arvalid <= 0;
            while (!rvalid) @(posedge aclk);
            data = rdata;
            @(posedge aclk);
        end
    endtask

    reg [31:0] read_data;

    initial begin
        // Reset
        aresetn = 0;
        repeat(10) @(posedge aclk);
        aresetn = 1;
        repeat(5) @(posedge aclk);

        // 1. Read FPGA_REV (expect 0x52000006)
        axi_read(32'h00, read_data);
        $display("FPGA_REV    = 0x%08X (expect 0x52000006)", read_data);

        // 2. Write CLK_DIV = 0x06
        axi_write(32'h18, 32'h06);
        axi_read(32'h18, read_data);
        $display("CLK_DIV     = 0x%08X (expect 0x00000006)", read_data);

        // 3. Write TX data = 0x0000
        axi_write(32'h10, 32'h0000);

        // 4. Enable SPI (SPI_EN = bit 1)
        axi_write(32'h08, 32'h2);

        // 5. Start transfer (START = bit 0, SPI_EN = bit 1)
        axi_write(32'h08, 32'h3);

        // 6. Poll STATUS until BUSY clears
        read_data = 32'h1;
        while (read_data & 32'h1) begin
            axi_read(32'h0C, read_data);
            $display("SPI_STATUS  = 0x%08X", read_data);
        end

        // 7. Read RX register
        axi_read(32'h14, read_data);
        $display("SPI_RX      = 0x%08X  Light = %0d/255",
                 read_data, (read_data >> 4) & 8'hFF);

        // 8. Read all registers
        axi_read(32'h00, read_data); $display("FPGA_REV    = 0x%08X", read_data);
        axi_read(32'h04, read_data); $display("SW_RST      = 0x%08X", read_data);
        axi_read(32'h08, read_data); $display("SPI_CTRL    = 0x%08X", read_data);
        axi_read(32'h0C, read_data); $display("SPI_STATUS  = 0x%08X", read_data);
        axi_read(32'h10, read_data); $display("SPI_TX      = 0x%08X", read_data);
        axi_read(32'h14, read_data); $display("SPI_RX      = 0x%08X", read_data);
        axi_read(32'h18, read_data); $display("CLK_DIV     = 0x%08X", read_data);

        // 9. Software reset
        axi_write(32'h04, 32'h1);
        $display("Software reset issued.");

        #1000;
        $display("Simulation complete.");
        $finish;
    end

endmodule

