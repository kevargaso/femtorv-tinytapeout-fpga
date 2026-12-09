`default_nettype none

// ECB_T8_T113 (Trion T20Q144) top level for the TinyTapeout FemtoRV SoC (tt_um_femto).
// The SoC is instantiated unchanged; this module only maps it to the board.
//
// Port names must match the Interface Designer instances.
//   clk          PLL_BR0 CLKOUT0 (ref: 33.333 MHz oscillator on pin 75)
//   pll_locked   PLL_BR0 LOCKED  -> SoC reset (held until the clock is stable)
//   flash_*      U8 W25Q80 (shared with the FPGA bitstream): pins 31 CS, 30 CLK, 29 DI, 28 DO
//   psram_*      U5 APS6404L in SPI mode: pins 111 CS, 113 CLK, 112 DI, 110 DO
//   uart_rx/tx   FT2232H channel B through J13 jumpers 1-3 / 2-4: pins 142 RX, 144 TX
//   led          pin 115 (J11 "P115")
module fpga_top (
    input  wire clk,
    input  wire pll_locked,

    output wire flash_clk,
    output wire flash_cs_n,
    output wire flash_mosi,
    input  wire flash_miso,

    output wire psram_clk,
    output wire psram_cs_n,
    output wire psram_mosi,
    input  wire psram_miso,

    input  wire uart_rx,
    output wire uart_tx,

    output wire led,
    output wire dbg_cs_n,
    output wire dbg_clk,
    output wire dbg_mosi,
    output wire dbg_miso,
    output wire dbg_tx,
    output wire dbg_cs_ram_n
);

  wire spi_sck, spi_mosi, spi_cs_flash_n, spi_cs_ram_n;
  wire spi_miso = spi_cs_ram_n ? flash_miso : psram_miso;
  wire [1:0] unused;

  assign flash_clk = spi_sck;
  assign flash_mosi = spi_mosi;
  assign flash_cs_n = spi_cs_flash_n;
  assign psram_clk = spi_sck;
  assign psram_mosi = spi_mosi;
  assign psram_cs_n = spi_cs_ram_n;

  assign dbg_cs_n = spi_cs_flash_n;
  assign dbg_clk = spi_sck;
  assign dbg_mosi = spi_mosi;
  assign dbg_miso = spi_miso;
  assign dbg_tx = uart_tx;
  assign dbg_cs_ram_n = spi_cs_ram_n;

  // Same pin mapping as femto_UN/info.yaml
  tt_um_femto tt0 (
      .clk    (clk),
      .rst_n  (pll_locked),
      .ena    (1'b1),
      .ui_in  ({5'b00000, uart_rx, 1'b0, spi_miso}),
      .uo_out ({uart_tx, led, unused, spi_cs_ram_n, spi_cs_flash_n, spi_sck, spi_mosi}),
      .uio_in (8'h00),
      .uio_out(),
      .uio_oe ()
  );

  // The FPGA bitstream occupies flash 0x000000-0x0A014A, so the CPU code starts at 0x0A1000.
  defparam tt0.femto0.spi_ctrl.FLASH_OFFSET = 24'h0A1000;

endmodule
`default_nettype wire
