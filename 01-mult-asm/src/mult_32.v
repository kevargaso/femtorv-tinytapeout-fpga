// ============================================================
// mult_32.v
// Multiplicador serie por corrimiento y suma (shift-add) NxN -> 2N.
// Instancia los 5 bloques: control_mult, lsr, rsr, acc, comp.
//
//            +-----------+   sh/reset/add    +---------+
//   init --->|  control  |------------------>|  lsr    |--w_A-->+-------+
//   rst  --->|  (FSM)    |<--z, lsb_B--+     |  rsr    |--w_B   |  acc  |--> pp
//            +-----------+             |     +---------+   |    +-------+
//                  |                   +--------[ comp ]<--+
//                  +--> done
// ============================================================
module mult_32 #(
    parameter N = 16
)(
    input  wire           clk,
    input  wire           rst,
    input  wire           init,
    input  wire [N-1:0]   A,     // multiplicando
    input  wire [N-1:0]   B,     // multiplicador
    output wire [2*N-1:0] pp,    // producto
    output wire           done
);

    // senales internas (mismos nombres del diagrama RTL)
    wire           w_sh;
    wire           w_reset;
    wire           w_add;
    wire           w_z;
    wire           w_lsb;
    wire [2*N-1:0] w_A;
    wire [N-1:0]   w_B;

    rsr #(.N(N)) rsr0 (
        .clk   (clk),
        .in_B  (B),
        .shift (w_sh),
        .load  (w_reset),
        .s_B   (w_B)
    );

    lsr #(.N(N)) lsr0 (
        .clk   (clk),
        .in_A  (A),
        .shift (w_sh),
        .load  (w_reset),
        .s_A   (w_A)
    );

    comp #(.N(N)) comp0 (
        .B     (w_B),
        .z     (w_z),
        .lsb_B (w_lsb)
    );

    acc #(.N(N)) acc0 (
        .clk   (clk),
        .A     (w_A),
        .add   (w_add),
        .rst   (w_reset),
        .pp    (pp)
    );

    control_mult control0 (
        .clk   (clk),
        .rst   (rst),
        .init  (init),
        .lsb_B (w_lsb),
        .z     (w_z),
        .sh    (w_sh),
        .reset (w_reset),
        .add   (w_add),
        .done  (done)
    );

endmodule
