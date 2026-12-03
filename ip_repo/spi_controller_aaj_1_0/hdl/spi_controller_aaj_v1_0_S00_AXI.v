`timescale 1 ns / 1 ps
 
	module spi_controller_aaj_v1_0_S00_AXI #
	(
		// Users to add parameters here
 
		// User parameters ends
		// Do not modify the parameters beyond this line
 
		// Width of S_AXI data bus
		parameter integer C_S_AXI_DATA_WIDTH	= 32,
		// Width of S_AXI address bus
		parameter integer C_S_AXI_ADDR_WIDTH	= 6
	)
	(
		// Users to add ports here
		output wire sclk,
		output wire cs_n,
		output wire MOSI,
		input  wire MISO,
		// User ports ends
 
		// Do not modify the ports beyond this line
 
		// Global Clock Signal
		input wire  S_AXI_ACLK,
		// Global Reset Signal. This Signal is Active LOW
		input wire  S_AXI_ARESETN,
		input wire [C_S_AXI_ADDR_WIDTH-1 : 0] S_AXI_AWADDR,
		input wire [2 : 0] S_AXI_AWPROT,
		input wire  S_AXI_AWVALID,
		output wire  S_AXI_AWREADY,
		input wire [C_S_AXI_DATA_WIDTH-1 : 0] S_AXI_WDATA,
		input wire [(C_S_AXI_DATA_WIDTH/8)-1 : 0] S_AXI_WSTRB,
		input wire  S_AXI_WVALID,
		output wire  S_AXI_WREADY,
		output wire [1 : 0] S_AXI_BRESP,
		output wire  S_AXI_BVALID,
		input wire  S_AXI_BREADY,
		input wire [C_S_AXI_ADDR_WIDTH-1 : 0] S_AXI_ARADDR,
		input wire [2 : 0] S_AXI_ARPROT,
		input wire  S_AXI_ARVALID,
		output wire  S_AXI_ARREADY,
		output wire [C_S_AXI_DATA_WIDTH-1 : 0] S_AXI_RDATA,
		output wire [1 : 0] S_AXI_RRESP,
		output wire  S_AXI_RVALID,
		input wire  S_AXI_RREADY
	);
 
	// AXI4LITE signals
	reg [C_S_AXI_ADDR_WIDTH-1 : 0] 	axi_awaddr;
	reg  	axi_awready;
	reg  	axi_wready;
	reg [1 : 0] 	axi_bresp;
	reg  	axi_bvalid;
	reg [C_S_AXI_ADDR_WIDTH-1 : 0] 	axi_araddr;
	reg  	axi_arready;
	reg [C_S_AXI_DATA_WIDTH-1 : 0] 	axi_rdata;
	reg [1 : 0] 	axi_rresp;
	reg  	axi_rvalid;
 
	localparam integer ADDR_LSB = (C_S_AXI_DATA_WIDTH/32) + 1;
	localparam integer OPT_MEM_ADDR_BITS = 3;
 
	// User logic internal signals
	reg          spi_en;
	reg [7:0]    clk_div;
	reg          start;
	reg          sw_rst;
	wire         spi_rst_n;
	reg [15:0]   tx_data;
	wire         busy;
	wire         done;
	reg          done_latched;
	wire [15:0]  rx_data_wire;
	reg [15:0]   rx_data_latched;
 
	assign spi_rst_n = S_AXI_ARESETN & ~sw_rst;
 
	wire	 slv_reg_rden;
	wire	 slv_reg_wren;
	reg [C_S_AXI_DATA_WIDTH-1:0]	 reg_data_out;
	integer	 byte_index;
	reg	 aw_en;
 
	// I/O Connections assignments
	assign S_AXI_AWREADY	= axi_awready;
	assign S_AXI_WREADY	= axi_wready;
	assign S_AXI_BRESP	= axi_bresp;
	assign S_AXI_BVALID	= axi_bvalid;
	assign S_AXI_ARREADY	= axi_arready;
	assign S_AXI_RDATA	= axi_rdata;
	assign S_AXI_RRESP	= axi_rresp;
	assign S_AXI_RVALID	= axi_rvalid;
 
	// Implement axi_awready generation
	always @( posedge S_AXI_ACLK )
	begin
	  if ( S_AXI_ARESETN == 1'b0 )
	    begin
	      axi_awready <= 1'b0;
	      aw_en <= 1'b1;
	    end
	  else
	    begin
	      if (~axi_awready && S_AXI_AWVALID && S_AXI_WVALID && aw_en)
	        begin
	          axi_awready <= 1'b1;
	          aw_en <= 1'b0;
	        end
	        else if (S_AXI_BREADY && axi_bvalid)
	            begin
	              aw_en <= 1'b1;
	              axi_awready <= 1'b0;
	            end
	      else
	        begin
	          axi_awready <= 1'b0;
	        end
	    end
	end
 
	// Implement axi_awaddr latching
	always @( posedge S_AXI_ACLK )
	begin
	  if ( S_AXI_ARESETN == 1'b0 )
	    begin
	      axi_awaddr <= 0;
	    end
	  else
	    begin
	      if (~axi_awready && S_AXI_AWVALID && S_AXI_WVALID && aw_en)
	        begin
	          axi_awaddr <= S_AXI_AWADDR;
	        end
	    end
	end
 
	// Implement axi_wready generation
	always @( posedge S_AXI_ACLK )
	begin
	  if ( S_AXI_ARESETN == 1'b0 )
	    begin
	      axi_wready <= 1'b0;
	    end
	  else
	    begin
	      if (~axi_wready && S_AXI_WVALID && S_AXI_AWVALID && aw_en )
	        begin
	          axi_wready <= 1'b1;
	        end
	      else
	        begin
	          axi_wready <= 1'b0;
	        end
	    end
	end
 
	assign slv_reg_wren = axi_wready && S_AXI_WVALID && axi_awready && S_AXI_AWVALID;
 
	// AXI Write Logic - user registers
	always @( posedge S_AXI_ACLK )
	begin
	  if ( S_AXI_ARESETN == 1'b0 )
	    begin
	      spi_en  <= 1'b0;
	      clk_div <= 8'h00;
	      start   <= 1'b0;
	      sw_rst  <= 1'b0;
	      tx_data <= 16'h0;
	    end
	  else
	    begin
	      // Self-clear start and sw_rst every cycle
	      start  <= 1'b0;
	      sw_rst <= 1'b0;
 
	      if (slv_reg_wren)
	        begin
	          case ( axi_awaddr[ADDR_LSB+OPT_MEM_ADDR_BITS:ADDR_LSB] )
	            4'h1: sw_rst <= S_AXI_WDATA[0];           // SW_RST_REG[0]
	            4'h2: begin
	                    spi_en <= S_AXI_WDATA[1];          // SPI_CTRL_REG[1] = SPI_EN
	                    start  <= S_AXI_WDATA[0];          // SPI_CTRL_REG[0] = START (self-clears)
	                  end
	            4'h4: tx_data <= S_AXI_WDATA[15:0];       // SPI_TX_REG[15:0]
	            4'h6: clk_div <= S_AXI_WDATA[7:0];        // SPI_CLK_DIV_REG[7:0]
	            default: ;
	          endcase
	        end
	    end
	end
 
	// Implement write response logic
	always @( posedge S_AXI_ACLK )
	begin
	  if ( S_AXI_ARESETN == 1'b0 )
	    begin
	      axi_bvalid  <= 0;
	      axi_bresp   <= 2'b0;
	    end
	  else
	    begin
	      if (axi_awready && S_AXI_AWVALID && ~axi_bvalid && axi_wready && S_AXI_WVALID)
	        begin
	          axi_bvalid <= 1'b1;
	          axi_bresp  <= 2'b0;
	        end
	      else
	        begin
	          if (S_AXI_BREADY && axi_bvalid)
	            begin
	              axi_bvalid <= 1'b0;
	            end
	        end
	    end
	end
 
	// Implement axi_arready generation
	always @( posedge S_AXI_ACLK )
	begin
	  if ( S_AXI_ARESETN == 1'b0 )
	    begin
	      axi_arready <= 1'b0;
	      axi_araddr  <= 32'b0;
	    end
	  else
	    begin
	      if (~axi_arready && S_AXI_ARVALID)
	        begin
	          axi_arready <= 1'b1;
	          axi_araddr  <= S_AXI_ARADDR;
	        end
	      else
	        begin
	          axi_arready <= 1'b0;
	        end
	    end
	end
 
	// Implement axi_rvalid generation
	always @( posedge S_AXI_ACLK )
	begin
	  if ( S_AXI_ARESETN == 1'b0 )
	    begin
	      axi_rvalid <= 0;
	      axi_rresp  <= 0;
	    end
	  else
	    begin
	      if (axi_arready && S_AXI_ARVALID && ~axi_rvalid)
	        begin
	          axi_rvalid <= 1'b1;
	          axi_rresp  <= 2'b0;
	        end
	      else if (axi_rvalid && S_AXI_RREADY)
	        begin
	          axi_rvalid <= 1'b0;
	        end
	    end
	end
 
	assign slv_reg_rden = axi_arready & S_AXI_ARVALID & ~axi_rvalid;
 
	// AXI Read Logic - register map
	always @(*)
	begin
	  case ( axi_araddr[ADDR_LSB+OPT_MEM_ADDR_BITS:ADDR_LSB] )
	    4'h0 : reg_data_out <= 32'h52000006;                   // FPGA_REV_REG (read-only)
	    4'h1 : reg_data_out <= 32'h0;                          // SW_RST_REG reads back 0
	    4'h2 : reg_data_out <= {30'h0, spi_en, 1'b0};         // SPI_CTRL_REG (START reads 0)
	    4'h3 : reg_data_out <= {30'h0, done_latched, busy};    // SPI_STATUS_REG
	    4'h4 : reg_data_out <= {16'h0, tx_data};               // SPI_TX_REG
	    4'h5 : reg_data_out <= {16'h0, rx_data_latched};       // SPI_RX_REG
	    4'h6 : reg_data_out <= {24'h0, clk_div};               // SPI_CLK_DIV_REG
	    default : reg_data_out <= 32'h0;                       // Reserved - return 0
	  endcase
	end
 
	// Output register
	always @( posedge S_AXI_ACLK )
	begin
	  if ( S_AXI_ARESETN == 1'b0 )
	    begin
	      axi_rdata  <= 0;
	    end
	  else
	    begin
	      if (slv_reg_rden)
	        begin
	          axi_rdata <= reg_data_out;
	        end
	    end
	end
 
	//--------------------------------------------------
	// Done latch - capture rx_data when done pulses;
	// clear done_latched when software reads SPI_STATUS_REG.
	// If done and status read happen same cycle, done_latched sets (priority).
	//--------------------------------------------------
	always @( posedge S_AXI_ACLK )
	begin
	  if ( S_AXI_ARESETN == 1'b0 || sw_rst )
	    begin
	      done_latched    <= 1'b0;
	      rx_data_latched <= 16'h0;
	    end
	  else
	    begin
	      if (done)
	        begin
	          done_latched    <= 1'b1;
	          rx_data_latched <= rx_data_wire;
	        end
	      else if (slv_reg_rden && (axi_araddr[ADDR_LSB+OPT_MEM_ADDR_BITS:ADDR_LSB] == 4'h3))
	        begin
	          done_latched <= 1'b0;
	        end
	    end
	end
 
	// spi_master instantiation
	spi_master SPI_master_inst (
	  .sys_clk  (S_AXI_ACLK),
	  .sys_rst_n(spi_rst_n),
	  .spi_en   (spi_en),
	  .clk_div  (clk_div),
	  .start    (start),
	  .tx_data  (tx_data),
	  .MISO     (MISO),
	  .cs_n     (cs_n),
	  .sclk     (sclk),
	  .MOSI     (MOSI),
	  .rx_data  (rx_data_wire),
	  .busy     (busy),
	  .done     (done)
	);
 
	endmodule