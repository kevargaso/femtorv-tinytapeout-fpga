`default_nettype none

// Toggles `led` every TOGGLE_CYCLES clock cycles.
// Default: 2 s per level with the board's 33.333 MHz oscillator, slow enough for a multimeter.
module blinky #(
    parameter integer TOGGLE_CYCLES = 66_666_666
) (
    input  wire clk,
    input  wire rst_n,
    output reg  led
);
  reg [$clog2(TOGGLE_CYCLES)-1:0] count;

  always @(posedge clk or negedge rst_n) begin
    if (!rst_n) begin
      count <= 0;
      led   <= 1'b0;
    end else if (count == TOGGLE_CYCLES - 1) begin
      count <= 0;
      led   <= ~led;
    end else begin
      count <= count + 1'b1;
    end
  end
endmodule
