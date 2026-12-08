// ============================================================================
// Student : Elisabeth Virginia Putri Harmadianti
// File    : tm1638.v
// Project : PicoRV32 SoC with AXI4-Lite and TM1638
// Note    : Header/documentation pass; functional RTL is retained.
// ============================================================================

// Driver tampilan TM1638 (modul "LED&KEY"): 8 digit 7-segment + 8 LED.
// Hanya menulis ke modul; tombol tidak dibaca, jadi DIO selalu output.
//
// Tampilan:
//   4 digit kanan : value[15:0] dalam heksadesimal
//   4 digit kiri  : mati
//   8 LED         : value[7:0], bit 7 di LED paling kiri
//
// Urutan yang dikirim terus-menerus (LSB dulu, modul membaca saat CLK naik):
//   [0x40]                 mode tulis, alamat naik otomatis
//   [0xC0, 16 byte data]   byte genap = segmen digit, byte ganjil = LED
//   [0x8F]                 tampilan nyala, kecerahan maksimum
// Tiap kurung siku dibingkai oleh STB = 0.

module tm1638 #(
    parameter integer CLK_HALF = 24     // clock sistem per setengah periode CLK
                                        // (24 pada 12 MHz = CLK 250 kHz)
) (
    input             clk,
    input             rst_n,
    input      [15:0] value,
    output reg        tm_stb,
    output reg        tm_clk,
    output reg        tm_dio
);

    // ---------- pembagi clock ----------
    localparam integer DIV_W = (CLK_HALF > 1) ? $clog2(CLK_HALF) : 1;
    reg [DIV_W-1:0] div_cnt;
    wire tick = (div_cnt == CLK_HALF - 1);

    always @(posedge clk) begin
        if (!rst_n || tick) div_cnt <= 0;
        else                div_cnt <= div_cnt + 1'b1;
    end

    // ---------- byte yang dikirim ----------
    localparam [4:0] IDX_MODE = 5'd0;   // 0x40
    localparam [4:0] IDX_ADDR = 5'd1;   // 0xC0
    localparam [4:0] IDX_LAST = 5'd17;  // data ke-16 (indeks 2..17)
    localparam [4:0] IDX_CTRL = 5'd18;  // 0x8F

    reg [4:0]  idx;
    reg [2:0]  bit_n;
    reg [15:0] value_r;                 // disalin sekali per frame

    function [6:0] seg7(input [3:0] h); // bit 0 = a ... bit 6 = g
        case (h)
            4'h0: seg7 = 7'h3F;  4'h1: seg7 = 7'h06;
            4'h2: seg7 = 7'h5B;  4'h3: seg7 = 7'h4F;
            4'h4: seg7 = 7'h66;  4'h5: seg7 = 7'h6D;
            4'h6: seg7 = 7'h7D;  4'h7: seg7 = 7'h07;
            4'h8: seg7 = 7'h7F;  4'h9: seg7 = 7'h6F;
            4'hA: seg7 = 7'h77;  4'hB: seg7 = 7'h7C;
            4'hC: seg7 = 7'h39;  4'hD: seg7 = 7'h5E;
            4'hE: seg7 = 7'h79;  default: seg7 = 7'h71;
        endcase
    endfunction

    wire [4:0] data_n = idx - 5'd2;     // 0..15
    wire [2:0] pos    = data_n[3:1];    // posisi 0 (kiri) .. 7 (kanan)

    reg [3:0] nibble;
    always @* begin
        case (pos[1:0])
            2'd0: nibble = value_r[15:12];
            2'd1: nibble = value_r[11:8];
            2'd2: nibble = value_r[7:4];
            2'd3: nibble = value_r[3:0];
        endcase
    end

    reg [7:0] tx;
    always @* begin
        if      (idx == IDX_MODE) tx = 8'h40;
        else if (idx == IDX_ADDR) tx = 8'hC0;
        else if (idx == IDX_CTRL) tx = 8'h8F;
        else if (data_n[0])       tx = {7'b0, value_r[3'd7 - pos]};     // LED
        else if (pos[2])          tx = {1'b0, seg7(nibble)};            // digit 4..7
        else                      tx = 8'h00;                           // digit 0..3
    end

    wire group_end = (idx == IDX_MODE) || (idx == IDX_LAST) || (idx == IDX_CTRL);

    // ---------- FSM serial ----------
    localparam [2:0] S_START = 3'd0, S_LOW = 3'd1, S_HIGH = 3'd2,
                     S_STOP  = 3'd3, S_GAP = 3'd4;
    reg [2:0] state;

    always @(posedge clk) begin
        if (!rst_n) begin
            state   <= S_START;
            idx     <= IDX_MODE;
            bit_n   <= 3'd0;
            value_r <= 16'h0000;
            tm_stb  <= 1'b1;
            tm_clk  <= 1'b1;
            tm_dio  <= 1'b0;
        end else if (tick) begin
            case (state)
                S_START: begin
                    tm_stb <= 1'b0;
                    state  <= S_LOW;
                end
                S_LOW: begin
                    tm_clk <= 1'b0;
                    tm_dio <= tx[bit_n];
                    state  <= S_HIGH;
                end
                S_HIGH: begin
                    tm_clk <= 1'b1;
                    bit_n  <= bit_n + 3'd1;
                    state  <= S_LOW;
                    if (bit_n == 3'd7) begin
                        if (group_end) state <= S_STOP;
                        else           idx   <= idx + 5'd1;
                    end
                end
                S_STOP: begin
                    tm_stb <= 1'b1;
                    state  <= S_GAP;
                end
                S_GAP: begin
                    if (idx == IDX_CTRL) begin
                        idx     <= IDX_MODE;
                        value_r <= value;
                    end else begin
                        idx <= idx + 5'd1;
                    end
                    state <= S_START;
                end
                default: state <= S_START;
            endcase
        end
    end

endmodule
