`timescale 1ns / 1ps
`default_nettype none

// Checks that `led` toggles exactly every TOGGLE_CYCLES clocks once `rst_n` is released.
module blinky_tb;
  localparam integer TOGGLE_CYCLES = 5;

  reg  clk = 1'b0;
  reg  rst_n = 1'b0;
  wire led;

  blinky #(.TOGGLE_CYCLES(TOGGLE_CYCLES)) dut (
      .clk  (clk),
      .rst_n(rst_n),
      .led  (led)
  );

  always #15 clk = ~clk;

  integer errors = 0;
  integer i;
  reg     expected = 1'b0;

  initial begin
    repeat (3) @(posedge clk);
    if (led !== 1'b0) begin
      $display("FAIL: led must be 0 while in reset, got %b", led);
      errors = errors + 1;
    end

    // Release reset on the falling edge to avoid racing the DUT's rising-edge logic.
    @(negedge clk);
    rst_n = 1'b1;
    for (i = 1; i <= 4 * TOGGLE_CYCLES; i = i + 1) begin
      @(posedge clk);
      #1;
      if (i % TOGGLE_CYCLES == 0) expected = ~expected;
      if (led !== expected) begin
        $display("FAIL: cycle %0d expected led=%b, got %b", i, expected, led);
        errors = errors + 1;
      end
    end

    if (errors == 0) $display("PASS");
    $finish;
  end
endmodule
