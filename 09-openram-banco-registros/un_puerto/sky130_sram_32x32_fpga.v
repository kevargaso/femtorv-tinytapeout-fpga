// Synthesizable stand-in for the OpenRAM macro sky130_sram_32x32 (32 words x 33 bits, 1RW, 1 spare column).
// Same module name, ports and timing as the generated model: inputs are latched on the rising
// edge, the write and the read data happen on the falling edge.
// Use this file on the FPGA and sky130_sram_32x32.v (OpenRAM) for the chip. Never compile both.
module sky130_sram_32x32 #(
    parameter DATA_WIDTH = 33,
    parameter ADDR_WIDTH = 5,
    parameter VERBOSE    = 0
)(
    input                       clk0,
    input                       csb0,
    input                       web0,
    input                       spare_wen0,
    input      [ADDR_WIDTH-1:0] addr0,
    input      [DATA_WIDTH-1:0] din0,
    output reg [DATA_WIDTH-1:0] dout0
);

  reg [DATA_WIDTH-1:0] mem [0:(1<<ADDR_WIDTH)-1];

  reg                  csb0_r, web0_r, spare_wen0_r;
  reg [ADDR_WIDTH-1:0] addr0_r;
  reg [DATA_WIDTH-1:0] din0_r;

  always @(posedge clk0) begin
    csb0_r       <= csb0;
    web0_r       <= web0;
    spare_wen0_r <= spare_wen0;
    addr0_r      <= addr0;
    din0_r       <= din0;
  end

  // The spare column (bit DATA_WIDTH-1) is written only when spare_wen0 is high, as in the model.
  always @(negedge clk0) begin
    if (!csb0_r && !web0_r) begin
      mem[addr0_r][DATA_WIDTH-2:0] <= din0_r[DATA_WIDTH-2:0];
      if (spare_wen0_r)
        mem[addr0_r][DATA_WIDTH-1] <= din0_r[DATA_WIDTH-1];
    end
    if (!csb0_r && web0_r)
      dout0 <= mem[addr0_r];
  end

endmodule
