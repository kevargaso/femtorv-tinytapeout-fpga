`timescale 1ns / 1ps
// Testbench: fpga_femto top (fixed MappedSPIFlash + FLASH_OFFSET 0x0A1000) at 22.5 MHz,
// original PicoSoC flash model (samples MOSI on SCK rising edge) loaded with hello.bin at 0x0A1000.
// Prints every byte sent on uart_tx (208 clocks per bit).
module tb_fpga_femto;
  reg clk = 0;
  always #22.222 clk = ~clk;          // 22.5 MHz

  reg pll_locked = 0;
  initial #1000 pll_locked = 1;

  wire flash_clk, flash_cs_n, flash_mosi, flash_miso;
  wire psram_clk, psram_cs_n, psram_mosi;
  wire uart_tx, led;
  wire dbg_cs_n, dbg_clk, dbg_mosi, dbg_miso, dbg_tx;

  pullup (flash_miso);                // weak pull-up, as in the FPGA pin

  fpga_top dut (
    .clk(clk), .pll_locked(pll_locked),
    .flash_clk(flash_clk), .flash_cs_n(flash_cs_n), .flash_mosi(flash_mosi), .flash_miso(flash_miso),
    .psram_clk(psram_clk), .psram_cs_n(psram_cs_n), .psram_mosi(psram_mosi), .psram_miso(1'b1),
    .uart_rx(1'b1), .uart_tx(uart_tx), .led(led),
    .dbg_cs_n(dbg_cs_n), .dbg_clk(dbg_clk), .dbg_mosi(dbg_mosi), .dbg_miso(dbg_miso), .dbg_tx(dbg_tx)
  );

  spiflash flash0 (.csb(flash_cs_n), .clk(flash_clk), .io0(flash_mosi), .io1(flash_miso));



  // Internal signals copied to the testbench so GTKWave shows them
  wire [31:0] PC   = dut.tt0.femto0.CPU.PC;
  wire [31:0] t1   = dut.tt0.femto0.CPU.registerFile[6];
  wire [31:0] t2   = dut.tt0.femto0.CPU.registerFile[7];
  wire [31:0] t4   = dut.tt0.femto0.CPU.registerFile[29];
  wire [31:0] t6   = dut.tt0.femto0.CPU.registerFile[31];
  wire [31:0] mem_rdata = dut.tt0.femto0.mem_rdata;
  wire        rstrb = dut.tt0.femto0.mem_rstrb;
  wire [2:0]  spi_state = dut.tt0.femto0.mapped_spi_flash.state;
  wire [7:0]  uart_data_reg = dut.tt0.femto0.per_uart.d_in_uart;
  wire [7:0]  uart_ctrl_reg = dut.tt0.femto0.per_uart.uart_ctrl;

  // Bus monitor: every store, and the word the CPU sees when a fetch ends
  wire [31:0] a  = dut.tt0.femto0.mem_address;
  wire [31:0] wd = dut.tt0.femto0.mem_wdata;
  wire [3:0]  wm = dut.tt0.femto0.CPU.mem_wmask;
  wire        fb = dut.tt0.femto0.mapped_spi_flash_rbusy;
  reg fb_d = 0; integer nst = 0, nf = 0;
  always @(posedge clk) begin
    fb_d <= fb;
    if (wm != 0 && nst < 40) begin nst = nst + 1;
      $display("%t STORE addr=%08h data=%08h mask=%b", $time, a, wd, wm); end
    if (fb_d && !fb && nf < 30) begin nf = nf + 1;
      $display("%t FETCH addr=%08h rdata_al_bajar_rbusy=%08h", $time, a, dut.tt0.femto0.mem_rdata); end
  end


  integer cyc = 0;
  always @(posedge clk) if (pll_locked && cyc < 14) begin cyc = cyc + 1;
    $display("%t cyc%0d resetn=%b rstrb=%b rbusy=%b state=%0d CS_N=%b instr_rdata=%08h t1=%08h",
      $time, cyc, dut.tt0.femto0.resetn, dut.tt0.femto0.mem_rstrb, fb, dut.tt0.femto0.mapped_spi_flash.state,
      dut.tt0.femto0.mapped_spi_flash.CS_N, dut.tt0.femto0.mem_rdata, dut.tt0.femto0.CPU.registerFile[6]);
  end


  // Checker: a read strobe the flash controller does not see (state != WAIT_STRB on that falling edge)
  integer missed = 0;
  wire flash_sel = dut.tt0.femto0.cs[0];
  always @(negedge clk) if (pll_locked && dut.tt0.femto0.resetn && rstrb && flash_sel && spi_state != 3'd1) begin
    missed = missed + 1;
    $display("%t MISSED rstrb: PC=%08h spi_state=%0d", $time, PC, spi_state);
  end

  // UART monitor: 208 system clocks per bit
  integer k; reg [7:0] ch;
  initial begin
    forever begin
      @(negedge uart_tx);
      repeat (104) @(posedge clk);                 // middle of start bit
      for (k = 0; k < 8; k = k + 1) begin
        repeat (208) @(posedge clk);
        ch[k] = uart_tx;
      end
      repeat (208) @(posedge clk);
      $display("%t ns  UART 0x%02h '%s'", $time, ch, (ch >= 8'h20 && ch < 8'h7f) ? ch : 8'h2e);
    end
  end

  initial begin
    $dumpfile("tb_fpga_femto.vcd");
    $dumpvars(0, tb_fpga_femto);
    #3000000 begin $display("missed strobes: %0d", missed); $finish; end                              // 3 ms
  end
endmodule
