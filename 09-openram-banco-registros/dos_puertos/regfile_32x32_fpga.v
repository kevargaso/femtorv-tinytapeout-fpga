// Synthesizable stand-in for the OpenRAM macro regfile_32x32 (32 words x 32 bits, 1RW + 1R).
// Same module name, ports and timing as the generated model: inputs are latched on the rising
// edge, the write and the read data happen on the falling edge.
// Use this file on the FPGA and regfile_32x32.v (OpenRAM) for the chip. Never compile both.
module regfile_32x32 #(
    parameter DATA_WIDTH = 32,
    parameter ADDR_WIDTH = 5,
    parameter VERBOSE    = 0
)(
    input                       clk0,
    input                       csb0,
    input                       web0,
    input      [ADDR_WIDTH-1:0] addr0,
    input      [DATA_WIDTH-1:0] din0,
    output reg [DATA_WIDTH-1:0] dout0,
    input                       clk1,
    input                       csb1,
    input      [ADDR_WIDTH-1:0] addr1,
    output reg [DATA_WIDTH-1:0] dout1
);

  // A block RAM has one read port, so the memory is kept twice: both copies get every write.
  reg [DATA_WIDTH-1:0] mem_a [0:(1<<ADDR_WIDTH)-1];
  reg [DATA_WIDTH-1:0] mem_b [0:(1<<ADDR_WIDTH)-1];

  reg                  csb0_r, web0_r, csb1_r;
  reg [ADDR_WIDTH-1:0] addr0_r, addr1_r;
  reg [DATA_WIDTH-1:0] din0_r;

  always @(posedge clk0) begin
    csb0_r  <= csb0;
    web0_r  <= web0;
    addr0_r <= addr0;
    din0_r  <= din0;
  end

  always @(posedge clk1) begin
    csb1_r  <= csb1;
    addr1_r <= addr1;
  end

  always @(negedge clk0) begin
    if (!csb0_r && !web0_r) begin
      mem_a[addr0_r] <= din0_r;
      mem_b[addr0_r] <= din0_r;
    end
    if (!csb0_r && web0_r)
      dout0 <= mem_a[addr0_r];
  end

  always @(negedge clk1) begin
    if (!csb1_r)
      dout1 <= mem_b[addr1_r];
  end

endmodule
