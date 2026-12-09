// ============================================================
// comp.v
// Comparador puramente combinacional sobre el valor actual de B:
//   z     = 1 cuando B == 0  (condicion de fin del algoritmo)
//   lsb_B = bit menos significativo de B (decide si se suma)
// Sin always ni reg: solo asignaciones continuas -> sin latches.
// ============================================================
module comp #(
    parameter N = 16
)(
    input  wire [N-1:0] B,
    output wire         z,
    output wire         lsb_B
);

    assign z     = (B == {N{1'b0}});
    assign lsb_B = B[0];

endmodule
