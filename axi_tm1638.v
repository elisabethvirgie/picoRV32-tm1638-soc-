// ============================================================================
// Student : Elisabeth Virginia Putri Harmadianti
// File    : axi_tm1638.v
// Project : PicoRV32 SoC with AXI4-Lite and TM1638
// Note    : Header/documentation pass; functional RTL is retained.
// ============================================================================

// LED&KEY controller (TM1638) sebagai slave AXI4-Lite.
//
// Register map:
//   0x00 DATA : bit [15:0] ditampilkan di 4 digit kanan (heksadesimal),
//               bit [7:0] juga ditampilkan di 8 LED. Bisa dibaca kembali.
//
// Respons write (BVALID) ditahan WRITE_HOLD clock. CPU menunggu selama itu,
// sehingga firmware yang menulis tanpa delay tetap terbaca oleh mata.
// Protokol serial ke modul dikerjakan oleh tm1638.v. Tombol tidak dibaca.

module axi_tm1638 #(
    parameter integer WRITE_HOLD = 2_400_000,   // 0,2 detik pada 12 MHz
    parameter integer CLK_HALF   = 24           // CLK TM1638 = 250 kHz
) (
    input             clk,
    input             rst_n,

    input             s_axi_awvalid,
    output            s_axi_awready,
    input      [31:0] s_axi_awaddr,
    input             s_axi_wvalid,
    output            s_axi_wready,
    input      [31:0] s_axi_wdata,
    input      [3:0]  s_axi_wstrb,
    output reg        s_axi_bvalid,
    input             s_axi_bready,
    output reg [1:0]  s_axi_bresp,

    input             s_axi_arvalid,
    output            s_axi_arready,
    input      [31:0] s_axi_araddr,
    output reg        s_axi_rvalid,
    input             s_axi_rready,
    output reg [31:0] s_axi_rdata,
    output reg [1:0]  s_axi_rresp,

    // pin modul LED&KEY
    output            tm_stb,
    output            tm_clk,
    output            tm_dio
);
    localparam [1:0] RESP_OKAY = 2'b00, RESP_SLVERR = 2'b10;
    localparam integer HOLD_W = (WRITE_HOLD > 0) ? $clog2(WRITE_HOLD + 1) : 1;

    reg [15:0]       data_reg;
    reg              busy;              // menahan respons write
    reg [HOLD_W-1:0] hold_cnt;

    wire do_write = rst_n && s_axi_awvalid && s_axi_wvalid && !busy && !s_axi_bvalid;
    wire do_read  = rst_n && s_axi_arvalid && !s_axi_rvalid;

    assign s_axi_awready = do_write;
    assign s_axi_wready  = do_write;
    assign s_axi_arready = do_read;

    always @(posedge clk) begin
        if (!rst_n) begin
            data_reg     <= 16'h0000;
            busy         <= 1'b0;
            hold_cnt     <= {HOLD_W{1'b0}};
            s_axi_bvalid <= 1'b0;
            s_axi_bresp  <= RESP_OKAY;
            s_axi_rvalid <= 1'b0;
            s_axi_rdata  <= 32'b0;
            s_axi_rresp  <= RESP_OKAY;
        end else begin
            // write
            if (do_write) begin
                if (s_axi_awaddr == 32'h0) begin
                    if (s_axi_wstrb[0]) data_reg[7:0]  <= s_axi_wdata[7:0];
                    if (s_axi_wstrb[1]) data_reg[15:8] <= s_axi_wdata[15:8];
                    s_axi_bresp <= RESP_OKAY;
                end else begin
                    s_axi_bresp <= RESP_SLVERR;
                end
                busy     <= 1'b1;
                hold_cnt <= WRITE_HOLD;
            end else if (busy) begin
                if (hold_cnt == 0) begin
                    busy         <= 1'b0;
                    s_axi_bvalid <= 1'b1;
                end else begin
                    hold_cnt <= hold_cnt - 1'b1;
                end
            end else if (s_axi_bvalid && s_axi_bready) begin
                s_axi_bvalid <= 1'b0;
            end

            // read
            if (do_read) begin
                s_axi_rvalid <= 1'b1;
                s_axi_rdata  <= (s_axi_araddr == 32'h0) ? {16'b0, data_reg} : 32'b0;
                s_axi_rresp  <= (s_axi_araddr == 32'h0) ? RESP_OKAY : RESP_SLVERR;
            end else if (s_axi_rvalid && s_axi_rready) begin
                s_axi_rvalid <= 1'b0;
            end
        end
    end

    tm1638 #(
        .CLK_HALF(CLK_HALF)
    ) u_tm1638 (
        .clk(clk),
        .rst_n(rst_n),
        .value(data_reg),
        .tm_stb(tm_stb),
        .tm_clk(tm_clk),
        .tm_dio(tm_dio)
    );

endmodule
