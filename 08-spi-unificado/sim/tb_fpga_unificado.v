`timescale 1ns / 1ps
// Testbench: fpga_unificado top (Villa's Unified_SPI_Controller, shared SPI bus) at 22.5 MHz.
// Flash: original PicoSoC model with test_ram_load.bin at 0x0A1000.
// PSRAM: small behavioral model (READ 03 / WRITE 02 + 24-bit address; any other command is ignored).
// Prints every frame of the shared bus and every byte sent on uart_tx (208 clocks per bit).
module psram_model (input wire csb, input wire sck, input wire si, output wire so);
  reg [7:0] mem [0:65535];
  reg [7:0] sh, cmd, dout;
  reg [23:0] addr;
  integer nbits;
  reg so_en;
  assign so = (!csb && so_en) ? dout[7] : 1'bz;
  always @(negedge csb) begin nbits = 0; so_en = 0; cmd = 8'h00; end
  always @(posedge sck) if (!csb) begin
    sh = {sh[6:0], si}; nbits = nbits + 1;
    if (nbits == 8)  cmd = sh;
    if (nbits == 32) addr = {addr[15:0], sh}; else if (nbits == 16 || nbits == 24) addr = {addr[15:0], sh};
    if (cmd == 8'h02 && nbits > 32 && nbits % 8 == 0) begin mem[addr[15:0]] = sh; addr = addr + 1; end
  end
  always @(negedge sck) if (!csb && cmd == 8'h03 && nbits >= 32) begin
    if ((nbits - 32) % 8 == 0) begin dout = mem[addr[15:0]]; addr = addr + 1; so_en = 1; end
    else dout = {dout[6:0], 1'b0};
  end
endmodule

module tb_fpga_unificado;
  reg clk = 0;
  always #22.222 clk = ~clk;          // 22.5 MHz
  reg pll_locked = 0;
  initial #1000 pll_locked = 1;

  wire flash_clk, flash_cs_n, flash_mosi, flash_miso;
  wire psram_clk, psram_cs_n, psram_mosi, psram_miso;
  wire uart_tx, led;
  wire dbg_cs_n, dbg_clk, dbg_mosi, dbg_miso, dbg_tx, dbg_cs_ram_n;
  pullup (flash_miso);
  pulldown (psram_miso);

  fpga_top dut (
    .clk(clk), .pll_locked(pll_locked),
    .flash_clk(flash_clk), .flash_cs_n(flash_cs_n), .flash_mosi(flash_mosi), .flash_miso(flash_miso),
    .psram_clk(psram_clk), .psram_cs_n(psram_cs_n), .psram_mosi(psram_mosi), .psram_miso(psram_miso),
    .uart_rx(1'b1), .uart_tx(uart_tx), .led(led),
    .dbg_cs_n(dbg_cs_n), .dbg_clk(dbg_clk), .dbg_mosi(dbg_mosi), .dbg_miso(dbg_miso), .dbg_tx(dbg_tx),
    .dbg_cs_ram_n(dbg_cs_ram_n)
  );

  spiflash    flash0 (.csb(flash_cs_n), .clk(flash_clk), .io0(flash_mosi), .io1(flash_miso));
  psram_model ram0   (.csb(psram_cs_n), .sck(psram_clk), .si(psram_mosi), .so(psram_miso));

  // Frame logger on the shared bus (what the analyzer sees on J11)
  reg [7:0] mo, mi; integer nb = 0, nfl = 0, nram = 0;
  wire any_cs_n = dbg_cs_n & dbg_cs_ram_n;
  always @(negedge any_cs_n) begin nb = 0; if (nfl < 6 || !dbg_cs_ram_n) $write("%s ", !dbg_cs_ram_n ? "RAM  " : "FLASH"); end
  always @(posedge dbg_clk) if (!any_cs_n) begin
    mo = {mo[6:0], dbg_mosi}; mi = {mi[6:0], dbg_miso}; nb = nb + 1;
    if (nb % 8 == 0 && (nfl < 6 || !dbg_cs_ram_n)) $write("%02h/%02h ", mo, mi);
  end
  always @(posedge any_cs_n) if (pll_locked) begin
    if (!was_ram && nfl < 6) begin nfl = nfl + 1; $display(" <- %0d pulsos", nb); end
    else if (was_ram && nram < 12) begin nram = nram + 1; $display(" <- %0d pulsos", nb); end
    else if (was_ram) $display("");
  end
  reg was_ram; always @(negedge any_cs_n) was_ram = !dbg_cs_ram_n;

  // UART monitor: 208 system clocks per bit
  integer k; reg [7:0] ch;
  initial forever begin
    @(negedge uart_tx);
    repeat (104) @(posedge clk);
    for (k = 0; k < 8; k = k + 1) begin repeat (208) @(posedge clk); ch[k] = uart_tx; end
    repeat (208) @(posedge clk);
    $display("UART 0x%02h '%s'", ch, (ch >= 8'h20 && ch < 8'h7f) ? ch : 8'h2e);
  end

  initial begin
    $dumpfile("tb_fpga_unificado.vcd");
    $dumpvars(0, tb_fpga_unificado);
    #3000000 $finish;
  end
endmodule
