`timescale 1ns / 1ps
module tt_um_femto_TB();
// Testbench uses a 10 MHz clock
// Want to interface to 115200 baud UART
// 25000000 / 115200 = 217 Clocks Per Bit.
parameter tck              = 40;
parameter c_BIT_PERIOD     = 8680;
wire VPWR = 1'b1;
wire VGND = 1'b0;

   reg CLK;
   reg i;
   reg RESET; 
   wire LEDS;
   reg  RXD = 1'b0;
   wire TXD;
   wire spi_cs;
   wire spi_clk;
   wire spi_miso;
   wire spi_mosi;
   wire spi_cs_n_ram;
   wire spi_clk_ram;
   wire spi_miso_ram;
   wire spi_mosi_ram;

tt_um_femto uut(
    .clk    (CLK),
    .ena    (ena),
    .rst_n  (RESET),
`ifndef BENCH
    .VPWR   (VPWR),
    .VGND   (VGND),
`endif
    .ui_in  ({5'b00000, RXD, spi_miso_ram, spi_miso}),
    .uo_out ({TXD, LEDS, spi_clk, spi_clk_ram, spi_cs_n_ram, spi_cs, spi_mosi_ram, spi_mosi}));


  // Takes in input byte and serializes it 
  task UART_WRITE_BYTE;
    input [7:0] i_Data;
    integer     ii;
    begin

      // Send Start Bit
      RXD <= 1'b0;
      #(c_BIT_PERIOD);
      #1000;
      // Send Data Byte
      for (ii=0; ii<8; ii=ii+1)
        begin
          RXD <= i_Data[ii];
          #(c_BIT_PERIOD);
        end

      // Send Stop Bit
      RXD <= 1'b1;
      #(c_BIT_PERIOD);
     end
  endtask // UART_WRITE_BYTE

 spiflash flash0(
	.csb(spi_cs),
	.clk(spi_clk),
	.io0(spi_mosi), // MOSI
	.io1(spi_miso) // MISO
);


// spiram flashram0(
//   .CS(spi_cs_n_ram),     // Chip Select (activo en bajo)
//   .SCK(spi_clk_ram),    // SPI Clock
//   .SI(spi_mosi_ram),     // Serial Input (MOSI)
//   .SO(spi_miso_ram)     // Serial Output (MISO)
// );



  FRAM_SPI flashram0(
   .CSB(spi_cs_n_ram),     // Chip Select (activo en bajo)
   .SCK(spi_clk_ram),    // SPI Clock
   .SI(spi_mosi_ram),     // Serial Input (MOSI)
   .SO(spi_miso_ram),     // Serial Output (MISO)
   .VDD(reset_n),
   .WPB(1'b1)
  );




initial         CLK <= 0;
always #(tck/2) CLK <= ~CLK;


   reg[4:0] prev_LEDS = 0;
   initial begin
	 if(LEDS != prev_LEDS) begin
	    $display("LEDS = %b",LEDS);
	 end
	 prev_LEDS <= LEDS;
	
   end
   
   
       integer idx; 
   initial begin


    $dumpfile("tt_um_femto_TB.vcd");
    $dumpvars(1, tt_um_femto_TB);
    $dumpvars(0, tt_um_femto_TB.uut.ANTENNA_1.VPWR);
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.PC[10] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.PC[11] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.PC[12] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.PC[13] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.PC[14] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.PC[15] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.PC[16] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.PC[17] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.PC[18] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.PC[19] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.PC[1] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.PC[20] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.PC[21] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.PC[22] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.PC[23] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.PC[2] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.PC[3] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.PC[4] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.PC[5] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.PC[6] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.PC[7] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.PC[8] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.PC[9] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.registerFile[0][0] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.registerFile[0][10] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.registerFile[0][11] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.registerFile[0][12] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.registerFile[0][13] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.registerFile[0][14] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.registerFile[0][15] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.registerFile[0][16] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.registerFile[0][17] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.registerFile[0][18] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.registerFile[0][19] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.registerFile[0][1] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.registerFile[0][20] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.registerFile[0][21] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.registerFile[0][22] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.registerFile[0][23] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.registerFile[0][24] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.registerFile[0][25] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.registerFile[0][26] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.registerFile[0][27] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.registerFile[0][28] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.registerFile[0][29] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.registerFile[0][2] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.registerFile[0][30] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.registerFile[0][31] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.registerFile[0][3] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.registerFile[0][4] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.registerFile[0][5] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.registerFile[0][6] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.registerFile[0][7] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.registerFile[0][8] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.registerFile[0][9] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.registerFile[10][0] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.registerFile[10][10] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.registerFile[10][11] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.registerFile[10][12] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.registerFile[10][13] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.registerFile[10][14] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.registerFile[10][15] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.registerFile[10][16] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.registerFile[10][17] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.registerFile[10][18] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.registerFile[10][19] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.registerFile[10][1] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.registerFile[10][20] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.registerFile[10][21] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.registerFile[10][22] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.registerFile[10][23] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.registerFile[10][24] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.registerFile[10][25] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.registerFile[10][26] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.registerFile[10][27] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.registerFile[10][28] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.registerFile[10][29] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.registerFile[10][2] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.registerFile[10][30] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.registerFile[10][31] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.registerFile[10][3] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.registerFile[10][4] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.registerFile[10][5] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.registerFile[10][6] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.registerFile[10][7] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.registerFile[10][8] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.registerFile[10][9] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.registerFile[11][0] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.registerFile[11][10] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.registerFile[11][11] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.registerFile[11][12] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.registerFile[11][13] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.registerFile[11][14] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.registerFile[11][15] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.registerFile[11][16] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.registerFile[11][17] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.registerFile[11][18] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.registerFile[11][19] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.registerFile[11][1] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.registerFile[11][20] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.registerFile[11][21] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.registerFile[11][22] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.registerFile[11][23] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.registerFile[11][24] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.registerFile[11][25] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.registerFile[11][26] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.registerFile[11][27] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.registerFile[11][28] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.registerFile[11][29] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.registerFile[11][2] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.registerFile[11][30] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.registerFile[11][31] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.registerFile[11][3] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.registerFile[11][4] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.registerFile[11][5] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.registerFile[11][6] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.registerFile[11][7] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.registerFile[11][8] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.registerFile[11][9] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.registerFile[12][0] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.registerFile[12][10] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.registerFile[12][11] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.registerFile[12][12] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.registerFile[12][13] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.registerFile[12][14] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.registerFile[12][15] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.registerFile[12][16] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.registerFile[12][17] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.registerFile[12][18] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.registerFile[12][19] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.registerFile[12][1] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.registerFile[12][20] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.registerFile[12][21] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.registerFile[12][22] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.registerFile[12][23] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.registerFile[12][24] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.registerFile[12][25] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.registerFile[12][26] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.registerFile[12][27] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.registerFile[12][28] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.registerFile[12][29] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.registerFile[12][2] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.registerFile[12][30] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.registerFile[12][31] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.registerFile[12][3] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.registerFile[12][4] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.registerFile[12][5] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.registerFile[12][6] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.registerFile[12][7] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.registerFile[12][8] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.registerFile[12][9] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.registerFile[13][0] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.registerFile[13][10] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.registerFile[13][11] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.registerFile[13][12] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.registerFile[13][13] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.registerFile[13][14] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.registerFile[13][15] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.registerFile[13][16] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.registerFile[13][17] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.registerFile[13][18] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.registerFile[13][19] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.registerFile[13][1] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.registerFile[13][20] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.registerFile[13][21] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.registerFile[13][22] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.registerFile[13][23] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.registerFile[13][24] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.registerFile[13][25] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.registerFile[13][26] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.registerFile[13][27] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.registerFile[13][28] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.registerFile[13][29] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.registerFile[13][2] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.registerFile[13][30] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.registerFile[13][31] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.registerFile[13][3] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.registerFile[13][4] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.registerFile[13][5] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.registerFile[13][6] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.registerFile[13][7] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.registerFile[13][8] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.registerFile[13][9] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.registerFile[14][0] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.registerFile[14][10] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.registerFile[14][11] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.registerFile[14][12] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.registerFile[14][13] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.registerFile[14][14] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.registerFile[14][15] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.registerFile[14][16] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.registerFile[14][17] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.registerFile[14][18] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.registerFile[14][19] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.registerFile[14][1] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.registerFile[14][20] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.registerFile[14][21] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.registerFile[14][22] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.registerFile[14][23] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.registerFile[14][24] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.registerFile[14][25] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.registerFile[14][26] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.registerFile[14][27] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.registerFile[14][28] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.registerFile[14][29] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.registerFile[14][2] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.registerFile[14][30] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.registerFile[14][31] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.registerFile[14][3] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.registerFile[14][4] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.registerFile[14][5] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.registerFile[14][6] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.registerFile[14][7] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.registerFile[14][8] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.registerFile[14][9] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.registerFile[15][0] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.registerFile[1][0] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.registerFile[1][10] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.registerFile[1][11] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.registerFile[1][12] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.registerFile[1][13] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.registerFile[1][14] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.registerFile[1][15] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.registerFile[1][16] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.registerFile[1][17] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.registerFile[1][18] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.registerFile[1][19] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.registerFile[1][1] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.registerFile[1][20] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.registerFile[1][21] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.registerFile[1][22] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.registerFile[1][23] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.registerFile[1][24] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.registerFile[1][25] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.registerFile[1][26] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.registerFile[1][27] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.registerFile[1][28] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.registerFile[1][29] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.registerFile[1][2] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.registerFile[1][30] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.registerFile[1][31] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.registerFile[1][3] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.registerFile[1][4] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.registerFile[1][5] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.registerFile[1][6] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.registerFile[1][7] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.registerFile[1][8] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.registerFile[1][9] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.registerFile[2][0] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.registerFile[2][10] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.registerFile[2][11] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.registerFile[2][12] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.registerFile[2][13] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.registerFile[2][14] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.registerFile[2][15] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.registerFile[2][16] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.registerFile[2][17] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.registerFile[2][18] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.registerFile[2][19] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.registerFile[2][1] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.registerFile[2][20] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.registerFile[2][21] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.registerFile[2][22] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.registerFile[2][23] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.registerFile[2][24] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.registerFile[2][25] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.registerFile[2][26] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.registerFile[2][27] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.registerFile[2][28] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.registerFile[2][29] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.registerFile[2][2] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.registerFile[2][30] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.registerFile[2][31] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.registerFile[2][3] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.registerFile[2][4] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.registerFile[2][5] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.registerFile[2][6] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.registerFile[2][7] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.registerFile[2][8] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.registerFile[2][9] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.registerFile[3][0] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.registerFile[3][10] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.registerFile[3][11] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.registerFile[3][12] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.registerFile[3][13] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.registerFile[3][14] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.registerFile[3][15] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.registerFile[3][16] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.registerFile[3][17] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.registerFile[3][18] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.registerFile[3][19] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.registerFile[3][1] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.registerFile[3][20] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.registerFile[3][21] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.registerFile[3][22] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.registerFile[3][23] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.registerFile[3][24] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.registerFile[3][25] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.registerFile[3][26] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.registerFile[3][27] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.registerFile[3][28] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.registerFile[3][29] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.registerFile[3][2] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.registerFile[3][30] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.registerFile[3][31] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.registerFile[3][3] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.registerFile[3][4] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.registerFile[3][5] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.registerFile[3][6] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.registerFile[3][7] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.registerFile[3][8] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.registerFile[3][9] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.registerFile[4][0] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.registerFile[4][10] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.registerFile[4][11] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.registerFile[4][12] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.registerFile[4][13] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.registerFile[4][14] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.registerFile[4][15] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.registerFile[4][16] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.registerFile[4][17] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.registerFile[4][18] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.registerFile[4][19] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.registerFile[4][1] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.registerFile[4][20] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.registerFile[4][21] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.registerFile[4][22] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.registerFile[4][23] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.registerFile[4][24] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.registerFile[4][25] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.registerFile[4][26] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.registerFile[4][27] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.registerFile[4][28] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.registerFile[4][29] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.registerFile[4][2] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.registerFile[4][30] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.registerFile[4][31] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.registerFile[4][3] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.registerFile[4][4] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.registerFile[4][5] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.registerFile[4][6] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.registerFile[4][7] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.registerFile[4][8] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.registerFile[4][9] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.registerFile[5][0] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.registerFile[5][10] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.registerFile[5][11] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.registerFile[5][12] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.registerFile[5][13] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.registerFile[5][14] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.registerFile[5][15] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.registerFile[5][16] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.registerFile[5][17] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.registerFile[5][18] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.registerFile[5][19] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.registerFile[5][1] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.registerFile[5][20] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.registerFile[5][21] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.registerFile[5][22] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.registerFile[5][23] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.registerFile[5][24] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.registerFile[5][25] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.registerFile[5][26] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.registerFile[5][27] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.registerFile[5][28] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.registerFile[5][29] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.registerFile[5][2] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.registerFile[5][30] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.registerFile[5][31] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.registerFile[5][3] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.registerFile[5][4] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.registerFile[5][5] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.registerFile[5][6] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.registerFile[5][7] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.registerFile[5][8] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.registerFile[5][9] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.registerFile[6][0] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.registerFile[6][10] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.registerFile[6][11] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.registerFile[6][12] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.registerFile[6][13] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.registerFile[6][14] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.registerFile[6][15] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.registerFile[6][16] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.registerFile[6][17] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.registerFile[6][18] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.registerFile[6][19] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.registerFile[6][1] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.registerFile[6][20] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.registerFile[6][21] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.registerFile[6][22] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.registerFile[6][23] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.registerFile[6][24] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.registerFile[6][25] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.registerFile[6][26] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.registerFile[6][27] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.registerFile[6][28] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.registerFile[6][29] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.registerFile[6][2] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.registerFile[6][30] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.registerFile[6][31] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.registerFile[6][3] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.registerFile[6][4] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.registerFile[6][5] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.registerFile[6][6] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.registerFile[6][7] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.registerFile[6][8] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.registerFile[6][9] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.registerFile[7][0] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.registerFile[7][10] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.registerFile[7][11] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.registerFile[7][12] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.registerFile[7][13] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.registerFile[7][14] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.registerFile[7][15] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.registerFile[7][16] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.registerFile[7][17] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.registerFile[7][18] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.registerFile[7][19] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.registerFile[7][1] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.registerFile[7][20] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.registerFile[7][21] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.registerFile[7][22] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.registerFile[7][23] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.registerFile[7][24] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.registerFile[7][25] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.registerFile[7][26] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.registerFile[7][27] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.registerFile[7][28] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.registerFile[7][29] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.registerFile[7][2] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.registerFile[7][30] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.registerFile[7][31] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.registerFile[7][3] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.registerFile[7][4] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.registerFile[7][5] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.registerFile[7][6] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.registerFile[7][7] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.registerFile[7][8] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.registerFile[7][9] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.registerFile[8][0] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.registerFile[8][10] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.registerFile[8][11] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.registerFile[8][12] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.registerFile[8][13] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.registerFile[8][14] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.registerFile[8][15] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.registerFile[8][16] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.registerFile[8][17] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.registerFile[8][18] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.registerFile[8][19] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.registerFile[8][1] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.registerFile[8][20] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.registerFile[8][21] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.registerFile[8][22] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.registerFile[8][23] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.registerFile[8][24] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.registerFile[8][25] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.registerFile[8][26] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.registerFile[8][27] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.registerFile[8][28] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.registerFile[8][29] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.registerFile[8][2] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.registerFile[8][30] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.registerFile[8][31] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.registerFile[8][3] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.registerFile[8][4] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.registerFile[8][5] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.registerFile[8][6] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.registerFile[8][7] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.registerFile[8][8] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.registerFile[8][9] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.registerFile[9][0] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.registerFile[9][10] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.registerFile[9][11] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.registerFile[9][12] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.registerFile[9][13] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.registerFile[9][14] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.registerFile[9][15] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.registerFile[9][16] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.registerFile[9][17] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.registerFile[9][18] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.registerFile[9][19] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.registerFile[9][1] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.registerFile[9][20] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.registerFile[9][21] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.registerFile[9][22] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.registerFile[9][23] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.registerFile[9][24] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.registerFile[9][25] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.registerFile[9][26] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.registerFile[9][27] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.registerFile[9][28] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.registerFile[9][29] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.registerFile[9][2] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.registerFile[9][30] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.registerFile[9][31] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.registerFile[9][3] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.registerFile[9][4] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.registerFile[9][5] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.registerFile[9][6] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.registerFile[9][7] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.registerFile[9][8] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.registerFile[9][9] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.reset );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.state[0] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.state[1] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.state[2] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.CPU.state[3] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.TXD );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.mapped_spi_flash.CLK );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.mapped_spi_flash.CS_N );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.mapped_spi_flash.MOSI );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.mapped_spi_ram.CLK );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.mapped_spi_ram.CS_N );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.mapped_spi_ram.MOSI );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.per_uart.d_in_uart[0] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.per_uart.d_in_uart[1] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.per_uart.d_in_uart[2] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.per_uart.d_in_uart[3] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.per_uart.d_in_uart[4] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.per_uart.d_in_uart[5] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.per_uart.d_in_uart[6] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.per_uart.d_in_uart[7] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.per_uart.rx_data[0] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.per_uart.rx_data[1] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.per_uart.rx_data[2] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.per_uart.rx_data[3] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.per_uart.rx_data[4] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.per_uart.rx_data[5] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.per_uart.rx_data[6] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.per_uart.rx_data[7] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.per_uart.uart0.txd_reg[0] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.per_uart.uart0.txd_reg[1] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.per_uart.uart0.txd_reg[2] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.per_uart.uart0.txd_reg[3] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.per_uart.uart0.txd_reg[4] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.per_uart.uart0.txd_reg[5] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.per_uart.uart0.txd_reg[6] );
    $dumpvars(0, tt_um_femto_TB.uut.\femto0.per_uart.uart0.txd_reg[7] );
    $dumpvars(0, tt_um_femto_TB.uut.clk);
    $dumpvars(0, tt_um_femto_TB.uut.ena);
    $dumpvars(0, tt_um_femto_TB.uut.rst_n);
    $dumpvars(0, tt_um_femto_TB.uut.ui_in);


    #0   RXD   = 1;
    #0   RESET = 0;
    #80  RESET = 0;
  #160 RESET = 1;
    #(tck*100000)
    UART_WRITE_BYTE(8'h38);
    #(tck*8000)

    UART_WRITE_BYTE(8'h2A);    // Operator *
    #(tck*8000)   

    UART_WRITE_BYTE(8'h39);
    #(tck*120000)

    UART_WRITE_BYTE(8'h38);
    #(tck*8000)

    UART_WRITE_BYTE(8'h2A);    // Operator *
    #(tck*8000)   

    UART_WRITE_BYTE(8'h37);
    #(tck*8000)

//    @(posedge CLK);
    #(tck*200000) $finish;
 end

endmodule

