// ============================================================================
// Student : Elisabeth Virginia Putri Harmadianti
// File    : top_soc_picorv32_tb.v
// Project : PicoRV32 SoC with AXI4-Lite and TM1638
// Note    : Header/documentation pass; functional RTL is retained.
// ============================================================================

// Testbench sistem: CPU menjalankan firmware.hex, dan model modul TM1638
// membaca pin STB/CLK/DIO. Tampilan harus 0000, 0003, 0006, ...
// Penahan write dan clock TM1638 dipendekkan agar simulasi cepat.
`timescale 1ns / 1ps

module top_soc_picorv32_tb;
    localparam integer HOLD = 4000;

    reg         clock = 1'b0;
    wire [15:0] gpio;
    wire        tm_stb, tm_clk, tm_dio;

    always #41.667 clock = ~clock;                  // 12 MHz

    top_soc_picorv32 #(
        .TM_WRITE_HOLD(HOLD), .TM_CLK_HALF(2)
    ) dut (
        .clock(clock), .gpio(gpio),
        .tm_stb(tm_stb), .tm_clk(tm_clk), .tm_dio(tm_dio)
    );

    integer errors = 0, frames = 0, changes = 0;
    integer cycle = 0, last_change = 0;
    always @(posedge clock) cycle = cycle + 1;

    // ---------- model TM1638 (membaca saat CLK naik, LSB dulu) ----------
    reg [7:0]  shift, command;
    reg [7:0]  ram [0:15];
    reg [15:0] value, shown = 16'h0000;
    integer    nbit = 0, nbyte = 0, i;

    function integer unseg(input [7:0] s);
        case (s)
            8'h3F: unseg = 0;   8'h06: unseg = 1;   8'h5B: unseg = 2;
            8'h4F: unseg = 3;   8'h66: unseg = 4;   8'h6D: unseg = 5;
            8'h7D: unseg = 6;   8'h07: unseg = 7;   8'h7F: unseg = 8;
            8'h6F: unseg = 9;   8'h77: unseg = 10;  8'h7C: unseg = 11;
            8'h39: unseg = 12;  8'h5E: unseg = 13;  8'h79: unseg = 14;
            8'h71: unseg = 15;  default: unseg = -1;
        endcase
    endfunction

    task fail(input [8*40-1:0] text);
        begin
            errors = errors + 1;
            $display("SALAH: %0s", text);
        end
    endtask

    always @(negedge tm_stb) begin
        nbit = 0;
        nbyte = 0;
    end

    always @(posedge tm_clk) if (tm_stb === 1'b0) begin
        shift = {tm_dio, shift[7:1]};
        nbit = nbit + 1;
        if (nbit == 8) begin
            nbit = 0;
            if (nbyte == 0) command = shift;
            else if (nbyte <= 16) ram[nbyte-1] = shift;
            nbyte = nbyte + 1;
        end
    end

    always @(posedge tm_stb) if (nbit == 0 && nbyte == 17) begin
        if (command !== 8'hC0) fail("perintah alamat salah");
        for (i = 0; i < 4; i = i + 1) begin
            if (ram[2*i] !== 8'h00) fail("digit kiri tidak mati");
            if (unseg(ram[8 + 2*i]) < 0) fail("pola segmen tidak dikenal");
            value[(3-i)*4 +: 4] = unseg(ram[8 + 2*i]);
        end
        for (i = 0; i < 8; i = i + 1)
            if (ram[2*i+1] !== {7'b0, value[7-i]}) fail("LED tidak sesuai nilai");
        if (value !== shown) begin
            if (value !== shown + 16'd3) fail("urutan bukan +3");
            if (changes > 1 && cycle - last_change < HOLD - 1000) fail("langkah terlalu cepat");
            changes = changes + 1;
            last_change = cycle;
            if (changes <= 8) $display("t=%0t display = %h", $time, value);
            shown = value;
        end
        frames = frames + 1;
    end

    // ---------- skenario ----------
    task check(input integer minimum);
        begin
            $display("frame=%0d perubahan=%0d salah=%0d tampil=%h gpio=%h",
                     frames, changes, errors, shown, gpio);
            if (errors != 0 || changes < minimum || frames < 10 ||
                dut.u_cpu.trap !== 1'b0 || gpio !== 16'h0000) begin
                $display("FAIL");
                $fatal(1);
            end
        end
    endtask

    initial begin
        repeat (60000) @(posedge clock);
        check(12);

        $display("PASS (sistem)");
        $finish;
    end
endmodule
