// ============================================================
// rsr.v
// Registro de corrimiento a la derecha (guarda B, multiplicador).
//   load  : carga paralela de B
//   shift : s_B = s_B >> 1
// ============================================================
module rsr #(
    parameter N = 16
)(
    input  wire         clk,
    input  wire [N-1:0] in_B,
    input  wire         shift,
    input  wire         load,
    output reg  [N-1:0] s_B
);

    always @(posedge clk) begin
        if (load)
            s_B <= in_B;
        else if (shift)
            s_B <= s_B >> 1;
    end

endmodule
