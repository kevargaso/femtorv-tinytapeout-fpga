// Controlador SPI RAM: protocolo 8-bit comando + 16-bit direccion.
// Escritura/lectura de palabras de 32 bits para la prueba test_ram_load.S.

module MappedSPIRAM(
    input wire          clk,
    input wire          reset,
    input wire          rd,
    input wire          wr,
    input wire [15:0]   word_address,
    input wire [31:0]   wdata,
    output wire [31:0]  rdata,
    output reg          rbusy,
    output reg          wbusy,
    output reg          CLK,
    output reg          CS_N,
    output wire         MOSI,
    input wire          MISO
);

parameter START      = 3'b000;
parameter WAIT_INST  = 3'b001;
parameter SEND       = 3'b010;
parameter RECEIVE    = 3'b011;
parameter WAIT_SCLK  = 3'b100;
parameter WREN_GAP   = 3'b101;   // CS# high between WREN and WRITE (FM25V02A tD >= 60 ns)

parameter divisor = 10;

reg edge_CLK;
reg [2:0] state;
reg [8:0] snd_bitcount;
reg [63:0] cmd_addr;
reg [5:0] rcv_bitcount;
reg [31:0] rcv_data;
reg [5:0] div_counter;

reg        pending_write;   // 1 = the WRITE frame follows the WREN frame
reg [63:0] write_cmd;       // WRITE frame kept while WREN is sent
reg [1:0]  gap_count;       // cycles with CS# high after WREN

reg clk_sample;
reg clk_shift;

// El SoC mapea la RAM en 0x00010000. El modelo tiene 32 KiB.
// word_address recibe mem_address[21:2] del SoC y su parte baja
// representa el indice de palabra dentro de ese rango de 32 KiB.
// El protocolo del modelo usa direcciones de BYTE de 16 bits.
wire [15:0] byte_address = {1'b0, word_address[12:0], 2'b00};

// En RV32 las palabras se almacenan little-endian; SPI envía MSB primero.
wire [31:0] spi_write_data = {
    wdata[7:0], wdata[15:8], wdata[23:16], wdata[31:24]
};

always @(negedge clk) begin
    if (!reset) begin
        clk_sample  <= 0;
        clk_shift   <= 0;
        CLK         <= 0;
        edge_CLK    <= 0;
        div_counter <= 0;
    end
    else begin
        if (CS_N == 1'b0) begin
            if (div_counter == (divisor / 2)) begin
                clk_sample  <= 1;
                clk_shift   <= 0;
                CLK         <= 1;
                edge_CLK    <= 1;
                div_counter <= div_counter + 1;
            end
            else if (div_counter >= divisor) begin
                clk_sample  <= 0;
                clk_shift   <= 1;
                CLK         <= 0;
                edge_CLK    <= 1;
                div_counter <= 0;
            end
            else begin
                clk_sample  <= 0;
                clk_shift   <= 0;
                edge_CLK    <= 0;
                div_counter <= div_counter + 1;
            end
        end
        else begin
            clk_sample  <= 0;
            clk_shift   <= 0;
            CLK         <= 0;
            edge_CLK    <= 0;
            div_counter <= 0;
        end
    end
end

always @(negedge clk) begin
    if (!reset) begin
        state    <= START;
        rbusy    <= 1'b0;
        wbusy    <= 1'b0;
        rcv_data <= 0;
        CS_N     <= 1;
        cmd_addr <= 0;
        pending_write <= 1'b0;
    end
    else begin
        case (state)

            START: begin
                CS_N         <= 1'b1;
                rbusy        <= 1'b0;
                snd_bitcount <= 6'd0;
                rcv_bitcount <= 6'd0;
                state        <= WAIT_INST;
                wbusy        <= 1'b0;
            end

            WAIT_INST: begin
                state <= WAIT_INST;

                if (rd) begin
                    CS_N         <= 1'b0;
                    rbusy        <= 1'b1;
                    snd_bitcount <= 9'd24;
                    cmd_addr     <= {8'h9F, byte_address, 40'd0};   // TEMPORARY TEST: RDID instead of READ (0x03)
                    state        <= WAIT_SCLK;
                    rcv_bitcount <= 6'd32;
                    wbusy        <= 1'b0;
                end

                else if (wr) begin
                    CS_N          <= 1'b0;
                    rbusy         <= 1'b0;
                    wbusy         <= 1'b1;
                    snd_bitcount  <= 9'd8;                    // only 8 bits: WREN
                    rcv_bitcount  <= 6'd0;
                    cmd_addr      <= {8'h06, 56'd0};          // WREN (FM25V02A needs it before every WRITE)
                    write_cmd     <= {8'h02, byte_address, spi_write_data, 8'd0};
                    pending_write <= 1'b1;
                    state         <= WAIT_SCLK;
                end
            end

            WAIT_SCLK: begin
                state <= SEND;
            end

            SEND: begin
                if (clk_shift) begin
                    if (snd_bitcount == 1) begin
                        snd_bitcount <= 0;
                        cmd_addr     <= {cmd_addr[62:0], 1'b1};

                        if (rcv_bitcount > 0)
                            state <= RECEIVE;
                        else if (pending_write) begin
                            CS_N      <= 1'b1;            // this CS# rising edge sets WEL in the F-RAM
                            gap_count <= 2'd0;
                            state     <= WREN_GAP;
                        end
                        else
                            state <= START;
                    end
                    else begin
                        snd_bitcount <= snd_bitcount - 6'd1;
                        cmd_addr     <= {cmd_addr[62:0], 1'b1};
                        state        <= SEND;
                    end
                end
            end

            RECEIVE: begin
                if (clk_sample) begin
                    if (rcv_bitcount == 1) begin
                        rcv_bitcount <= 0;
                        rcv_data     <= {rcv_data[30:0], MISO};
                        state        <= START;
                    end
                    else begin
                        rcv_bitcount <= rcv_bitcount - 6'd1;
                        rcv_data     <= {rcv_data[30:0], MISO};
                        state        <= RECEIVE;
                    end
                end
            end

            WREN_GAP: begin
                if (gap_count == 2'd2) begin            // 2 cycles high (89 ns at 22.5 MHz)
                    CS_N          <= 1'b0;
                    cmd_addr      <= write_cmd;
                    snd_bitcount  <= 9'd56;
                    pending_write <= 1'b0;
                    state         <= WAIT_SCLK;
                end
                else
                    gap_count <= gap_count + 2'd1;
            end

            default: begin
                state <= START;
            end

        endcase
    end
end

assign MOSI = cmd_addr[63];
// Convierte el orden de los 4 bytes recibidos por SPI a little-endian RV32.
assign rdata = {rcv_data[7:0], rcv_data[15:8],
                rcv_data[23:16], rcv_data[31:24]};

endmodule