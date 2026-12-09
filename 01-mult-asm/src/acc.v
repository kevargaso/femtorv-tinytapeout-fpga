// ============================================================
// acc.v
// Acumulador del producto parcial:  pp = pp + A
//   rst : pp = 0   (senal 'reset' de la unidad de control)
//   add : pp = pp + A
// ============================================================
module acc #(
    parameter N = 16
)(
    input  wire           clk,
    input  wire [2*N-1:0] A,
    input  wire           add,
    input  wire           rst,
    output reg  [2*N-1:0] pp
);

    always @(posedge clk) begin
        if (rst)
            pp <= {2*N{1'b0}};
        else if (add)
            pp <= pp + A;
    end

endmodule
