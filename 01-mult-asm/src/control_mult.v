// ============================================================
// control_mult.v
// Unidad de control del multiplicador serie (shift-add).
//
// FSM descrita con el estilo "dos procesos":
//   1) Registro de estado  : always @(posedge clk or posedge rst)
//   2) Logica combinacional: always @(*) con VALORES POR DEFECTO
//      para TODAS las salidas y para next_state.
// Al asignar un valor por defecto al inicio del bloque @(*),
// ninguna salida queda sin especificar en ningun estado, por lo
// que el sintetizador no infiere latches (ver libro, sec. 1.4
// "Inferencia de latch por descripcion incompleta").
//
// Diagrama ASM implementado:
//   S_IDLE : espera init. init=1 -> reset (PP=0, A=MD, B=MR)
//   S_OP   : B==0 ? -> S_DONE  |  LSB(B)=1 ? PP=PP+A  -> S_SHIFT
//   S_SHIFT: A=A<<1 , B=B>>1                          -> S_OP
//   S_DONE : done=1 ; init=1 -> reset y nueva operacion
// ============================================================
module control_mult (
    // ---- reloj y reset ----
    input  wire clk,
    input  wire rst,       // reset asincrono, activo alto
    // ---- entradas de control ----
    input  wire init,      // arranque de la multiplicacion
    input  wire lsb_B,     // bit menos significativo de B (desde comp)
    input  wire z,         // bandera B == 0            (desde comp)
    // ---- salidas hacia el datapath ----
    output reg  sh,        // desplazar LSR / RSR
    output reg  reset,     // cargar A, B y poner PP = 0
    output reg  add,       // PP = PP + A
    output reg  done       // resultado disponible en PP
);

    // ---- codificacion de estados ----
    localparam [1:0] S_IDLE  = 2'b00;
    localparam [1:0] S_OP    = 2'b01;
    localparam [1:0] S_SHIFT = 2'b10;
    localparam [1:0] S_DONE  = 2'b11;

    reg [1:0] state, next_state;

    // ---- 1) registro de estado ----
    always @(posedge clk or posedge rst) begin
        if (rst)
            state <= S_IDLE;
        else
            state <= next_state;
    end

    // ---- 2) logica de estado siguiente y de salidas (Mealy) ----
    always @(*) begin
        // valores por defecto: evitan latches
        sh         = 1'b0;
        reset      = 1'b0;
        add        = 1'b0;
        done       = 1'b0;
        next_state = state;

        case (state)
            S_IDLE: begin
                if (init) begin
                    reset      = 1'b1;      // PP=0, A=MD, B=MR
                    next_state = S_OP;
                end
            end

            S_OP: begin
                if (z) begin
                    next_state = S_DONE;    // B == 0 : fin
                end else begin
                    add        = lsb_B;     // LSB(B)=1 -> PP = PP + A
                    next_state = S_SHIFT;
                end
            end

            S_SHIFT: begin
                sh         = 1'b1;          // A<<1 , B>>1
                next_state = S_OP;
            end

            S_DONE: begin
                done = 1'b1;                // PP valido hasta un nuevo init
                if (init) begin
                    reset      = 1'b1;      // nueva multiplicacion
                    next_state = S_OP;
                end
            end

            default: next_state = S_IDLE;
        endcase
    end

`ifdef BENCH
    // nombre legible del estado para GTKWave (solo simulacion)
    reg [8*8:1] state_name;
    always @(*) begin
        case (state)
            S_IDLE  : state_name = "IDLE";
            S_OP    : state_name = "OP";
            S_SHIFT : state_name = "SHIFT";
            S_DONE  : state_name = "DONE";
            default : state_name = "???";
        endcase
    end
`endif

endmodule
