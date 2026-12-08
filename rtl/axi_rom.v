// ============================================================================
// Student : Elisabeth Virginia Putri Harmadianti
// File    : axi_rom.v
// Project : PicoRV32 SoC with AXI4-Lite and TM1638
// Note    : Header/documentation pass; functional RTL is retained.
// ============================================================================

// ROM AXI4-Lite (hanya baca), 2048 word x 32-bit = 8 KB, memakai block RAM.
//
// rtl/firmware.hex berisi SATU BYTE per baris. File itu diubah menjadi
// build/firmware32.hex (1 word per baris, little-endian) oleh tcl/hex2word.tcl.
// Kanal write tidak didukung: sinyalnya diberi nilai tetap.

module axi_rom #(
    parameter integer MEM_DEPTH = 2048,                 // dalam word
    parameter         INIT_FILE = "build/firmware32.hex"
) (
    input             clk,
    input             rst_n,

    // write (tidak didukung)
    input             s_axi_awvalid,
    output            s_axi_awready,
    input             s_axi_wvalid,
    output            s_axi_wready,
    output            s_axi_bvalid,
    input             s_axi_bready,
    output     [1:0]  s_axi_bresp,

    // read
    input             s_axi_arvalid,
    output            s_axi_arready,
    input      [31:0] s_axi_araddr,
    output            s_axi_rvalid,
    input             s_axi_rready,
    output     [31:0] s_axi_rdata,
    output     [1:0]  s_axi_rresp
);
    localparam integer AW = $clog2(MEM_DEPTH);

    reg [31:0] mem [0:MEM_DEPTH-1];
    initial $readmemh(INIT_FILE, mem);

    reg [31:0] rdata_r;                 // baca sinkron -> block RAM
    reg        read_en;

    always @(posedge clk) begin
        if (!rst_n) begin
            read_en <= 1'b0;
        end else if (s_axi_arvalid && s_axi_arready) begin
            rdata_r <= mem[s_axi_araddr[AW+1:2]];
            read_en <= 1'b1;
        end else if (s_axi_rvalid && s_axi_rready) begin
            read_en <= 1'b0;
        end
    end

    assign s_axi_arready = ~read_en;
    assign s_axi_rvalid  = read_en;
    assign s_axi_rdata   = rdata_r;
    assign s_axi_rresp   = 2'b00;

    assign s_axi_awready = 1'b0;
    assign s_axi_wready  = 1'b0;
    assign s_axi_bvalid  = 1'b0;
    assign s_axi_bresp   = 2'b00;

endmodule
