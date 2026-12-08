// ============================================================================
// Student : Elisabeth Virginia Putri Harmadianti
// File    : axi_ram.v
// Project : PicoRV32 SoC with AXI4-Lite and TM1638
// Note    : Header/documentation pass; functional RTL is retained.
// ============================================================================

// RAM AXI4-Lite, 512 word x 32-bit = 2 KB, memakai block RAM.
// Ukuran dibatasi agar muat di iCE40UP5K bersama ROM dan register CPU.
// Write diterima jika alamat dan data valid bersamaan; byte dipilih WSTRB.

module axi_ram #(
    parameter integer MEM_DEPTH = 512                   // dalam word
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
    output            s_axi_bvalid,
    input             s_axi_bready,
    output     [1:0]  s_axi_bresp,

    input             s_axi_arvalid,
    output            s_axi_arready,
    input      [31:0] s_axi_araddr,
    output            s_axi_rvalid,
    input             s_axi_rready,
    output     [31:0] s_axi_rdata,
    output     [1:0]  s_axi_rresp
);
    localparam integer AW = $clog2(MEM_DEPTH);
    localparam [1:0] S_IDLE = 2'd0, S_WRESP = 2'd1, S_RRESP = 2'd2;

    reg [31:0] mem [0:MEM_DEPTH-1];
    reg [31:0] rdata_r;
    reg [1:0]  state;

    wire idle     = rst_n && (state == S_IDLE);
    wire do_write = idle && s_axi_awvalid && s_axi_wvalid;
    wire do_read  = idle && s_axi_arvalid && !do_write;

    wire [AW-1:0] waddr = s_axi_awaddr[AW+1:2];
    wire [AW-1:0] raddr = s_axi_araddr[AW+1:2];

    // blok memori dipisah dari FSM agar dikenali sebagai block RAM
    always @(posedge clk) begin
        if (do_write) begin
            if (s_axi_wstrb[0]) mem[waddr][7:0]   <= s_axi_wdata[7:0];
            if (s_axi_wstrb[1]) mem[waddr][15:8]  <= s_axi_wdata[15:8];
            if (s_axi_wstrb[2]) mem[waddr][23:16] <= s_axi_wdata[23:16];
            if (s_axi_wstrb[3]) mem[waddr][31:24] <= s_axi_wdata[31:24];
        end
        if (do_read) rdata_r <= mem[raddr];
    end

    always @(posedge clk) begin
        if (!rst_n) begin
            state <= S_IDLE;
        end else begin
            case (state)
                S_IDLE:  if (do_write)     state <= S_WRESP;
                         else if (do_read) state <= S_RRESP;
                S_WRESP: if (s_axi_bready) state <= S_IDLE;
                S_RRESP: if (s_axi_rready) state <= S_IDLE;
                default:                   state <= S_IDLE;
            endcase
        end
    end

    assign s_axi_awready = do_write;
    assign s_axi_wready  = do_write;
    assign s_axi_arready = do_read;
    assign s_axi_bvalid  = (state == S_WRESP);
    assign s_axi_rvalid  = (state == S_RRESP);
    assign s_axi_rdata   = rdata_r;
    assign s_axi_bresp   = 2'b00;
    assign s_axi_rresp   = 2'b00;

endmodule
