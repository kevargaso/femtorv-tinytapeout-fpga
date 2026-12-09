`timescale 1ns / 1ps
// Testbench: FPGA top at 22.5 MHz with hello.bin at flash 0x0A1000.
// Prints the UART text and counts clocks per instruction fetch.
module tb_regfile;
  reg clk = 0;
  always #22.222 clk = ~clk;

  reg pll_locked = 0;
  initial #1000 pll_locked = 1;

  wire flash_clk, flash_cs_n, flash_mosi, flash_miso;
  wire psram_clk, psram_cs_n, psram_mosi;
  wire uart_tx, led;
  wire dbg_cs_n, dbg_clk, dbg_mosi, dbg_miso, dbg_tx;

  pullup (flash_miso);

  fpga_top dut (
    .clk(clk), .pll_locked(pll_locked),
    .flash_clk(flash_clk), .flash_cs_n(flash_cs_n), .flash_mosi(flash_mosi), .flash_miso(flash_miso),
    .psram_clk(psram_clk), .psram_cs_n(psram_cs_n), .psram_mosi(psram_mosi), .psram_miso(1'b1),
    .uart_rx(1'b1), .uart_tx(uart_tx), .led(led),
    .dbg_cs_n(dbg_cs_n), .dbg_clk(dbg_clk), .dbg_mosi(dbg_mosi), .dbg_miso(dbg_miso), .dbg_tx(dbg_tx)
  );

  spiflash flash0 (.csb(flash_cs_n), .clk(flash_clk), .io0(flash_mosi), .io1(flash_miso));

  integer nstore = 0;
  always @(posedge clk)
    if (dut.tt0.femto0.CPU.mem_wmask != 0 && nstore < 40) begin
      nstore = nstore + 1;
      $display("STORE addr=%08h data=%08h", dut.tt0.femto0.mem_address, dut.tt0.femto0.mem_wdata);
    end

  integer k; reg [7:0] ch;
  initial forever begin
    @(negedge uart_tx);
    repeat (104) @(posedge clk);
    for (k = 0; k < 8; k = k + 1) begin
      repeat (208) @(posedge clk);
      ch[k] = uart_tx;
    end
    repeat (208) @(posedge clk);
    $display("UART 0x%02h '%s'", ch, (ch >= 8'h20 && ch < 8'h7f) ? ch : 8'h2e);
  end

  initial #3000000 $finish;
endmodule
