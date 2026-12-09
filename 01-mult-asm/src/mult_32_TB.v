`timescale 1ns / 1ps
// ============================================================
// mult_32_TB.v
// Testbench autocomprobable del multiplicador mult_32.
// Sirve tanto para RTL como para las netlists post-sintesis
// (solo usa los puertos del modulo).
//   - Aplica reset asincrono.
//   - Para cada vector: carga A y B, pulsa init un ciclo, espera
//     done y compara pp con A*B calculado por el simulador.
//   - Imprime PASS/FAIL por vector y un resumen final.
// ============================================================
module mult_32_TB;
   parameter PERIOD          = 20;
   parameter real DUTY_CYCLE = 0.5;
   parameter N               = 16;

   reg              clk;
   reg              rst;
   reg              start;
   reg  [N-1:0]     A;
   reg  [N-1:0]     B;
   wire [2*N-1:0]   pp;
   wire             done;

   mult_32 uut (.clk(clk), .rst(rst), .init(start), .A(A), .B(B), .pp(pp), .done(done));

   // ---------------- reloj ----------------
   initial clk = 1'b0;
   always begin
      #(PERIOD-(PERIOD*DUTY_CYCLE)) clk = 1'b1;
      #(PERIOD*DUTY_CYCLE)          clk = 1'b0;
   end

   // ---------------- contadores ----------------
   integer errors  = 0;
   integer n_tests = 0;
   integer cycles;
   integer i;

   // ---------------- tarea: una multiplicacion ----------------
   task multiply;
      input [N-1:0] a;
      input [N-1:0] b;
      reg   [2*N-1:0] expected;
      begin
         expected = a * b;
         @(negedge clk);
         A = a; B = b; start = 1'b1;   // init durante un ciclo
         @(negedge clk);
         start = 1'b0;
         cycles = 1;
         while (!done) begin
            @(negedge clk);
            cycles = cycles + 1;
            if (cycles > 200) begin
               $display("TIMEOUT: A=%h B=%h", a, b);
               errors = errors + 1;
               $finish;
            end
         end
         n_tests = n_tests + 1;
         if (pp === expected)
            $display("PASS  A=0x%04h  B=0x%04h  pp=0x%08h  (%0d ciclos)", a, b, pp, cycles);
         else begin
            $display("FAIL  A=0x%04h  B=0x%04h  pp=0x%08h  esperado=0x%08h", a, b, pp, expected);
            errors = errors + 1;
         end
      end
   endtask

   // ---------------- estimulos ----------------
   initial begin
      $dumpfile("mult_32_TB.vcd");
      $dumpvars(0, mult_32_TB);

      rst = 1'b1; start = 1'b0; A = 16'h00F7; B = 16'h007F;
      #(2*PERIOD + 7) rst = 1'b0;          // reset asincrono
      repeat (2) @(negedge clk);

      // vector original del profesor
      multiply(16'h00F7, 16'h007F);
      // casos limite
      multiply(16'h0000, 16'h0000);
      multiply(16'h1234, 16'h0000);
      multiply(16'h0000, 16'h5678);
      multiply(16'h0001, 16'h0001);
      multiply(16'hFFFF, 16'h0001);
      multiply(16'h0001, 16'hFFFF);
      multiply(16'hFFFF, 16'hFFFF);
      multiply(16'h8000, 16'h8000);
      multiply(16'h1234, 16'h5678);
      multiply(16'hABCD, 16'h00FF);
      // vectores aleatorios
      for (i = 0; i < 8; i = i + 1)
         multiply($random, $random);

      // arranque directo desde DONE (init sin pasar por IDLE)
      multiply(16'h0003, 16'h0005);

      @(negedge clk);
      $display("------------------------------------------------");
      if (errors == 0)
         $display("RESULTADO: %0d pruebas, todas PASS", n_tests);
      else
         $display("RESULTADO: %0d pruebas, %0d FALLAS", n_tests, errors);
      $display("------------------------------------------------");
      repeat (5) @(negedge clk);
      $finish;
   end
endmodule
