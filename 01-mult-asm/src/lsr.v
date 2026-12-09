// ============================================================
// lsr.v
// Registro de corrimiento a la izquierda (guarda A, multiplicando).
// Tiene 2N bits porque A se desplaza hasta N posiciones y no se
// deben perder bits del producto parcial.
//   load  : carga paralela de A (extendida con ceros)
//   shift : s_A = s_A << 1
// ============================================================
module lsr #(
    parameter N = 16
)(
    input  wire           clk,
    input  wire [N-1:0]   in_A,
    input  wire           shift,
    input  wire           load,
    output reg  [2*N-1:0] s_A
);

    always @(posedge clk) begin
        if (load)
            s_A <= {{N{1'b0}}, in_A};
        else if (shift)
            s_A <= s_A << 1;
    end

endmodule
