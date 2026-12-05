// ============================================================================
// Student : Elisabeth Virginia Putri Harmadianti
// File    : top_soc_picorv32.v
// Project : PicoRV32 SoC with AXI4-Lite and TM1638
// Note    : Header/documentation pass; functional RTL is retained.
// ============================================================================

// Top level SoC: PicoRV32 + AXI4-Lite interconnect (1 master, 4 slave)
//
//   0x0000_0000  ROM    (axi_rom)      program dari rtl/firmware.hex
//   0x0001_0000  RAM    (axi_ram)      2 KB
//   0x0002_0000  GPIO   (axi_gpio)     16 pin
//   0x0003_0000  TM1638 (axi_tm1638)   modul LED&KEY
//
// Target: iCESugar v1.5 (iCE40UP5K-SG48), clock 12 MHz.

module top_soc_picorv32 #(
    parameter integer TM_WRITE_HOLD = 2_400_000,    // 0,2 detik per langkah
    parameter integer TM_CLK_HALF   = 24            // CLK TM1638 = 250 kHz
) (
    input         clock,
    inout  [15:0] gpio,
    output        tm_stb,
    output        tm_clk,
    output        tm_dio
);
    wire clk = clock;

    // Power-on reset: sistem ditahan 255 clock setelah konfigurasi FPGA.
    reg [7:0] por_cnt = 8'd0;
    always @(posedge clk)
        if (!(&por_cnt)) por_cnt <= por_cnt + 8'd1;
    wire rst_n = &por_cnt;

    // ---------------- bus CPU (master) ----------------
    wire         cpu_awvalid;
    wire         cpu_awready;
    wire [31:0]  cpu_awaddr;
    wire         cpu_wvalid;
    wire         cpu_wready;
    wire [31:0]  cpu_wdata;
    wire [3:0]   cpu_wstrb;
    wire         cpu_bvalid;
    wire         cpu_bready;
    wire [1:0]   cpu_bresp;
    wire         cpu_arvalid;
    wire         cpu_arready;
    wire [31:0]  cpu_araddr;
    wire         cpu_rvalid;
    wire         cpu_rready;
    wire [31:0]  cpu_rdata;
    wire [1:0]   cpu_rresp;
    wire [2:0] cpu_awprot, cpu_arprot;

    // ---------------- bus slave ----------------
    wire         rom_awvalid;
    wire         rom_awready;
    wire [31:0]  rom_awaddr;
    wire         rom_wvalid;
    wire         rom_wready;
    wire [31:0]  rom_wdata;
    wire [3:0]   rom_wstrb;
    wire         rom_bvalid;
    wire         rom_bready;
    wire [1:0]   rom_bresp;
    wire         rom_arvalid;
    wire         rom_arready;
    wire [31:0]  rom_araddr;
    wire         rom_rvalid;
    wire         rom_rready;
    wire [31:0]  rom_rdata;
    wire [1:0]   rom_rresp;

    wire         ram_awvalid;
    wire         ram_awready;
    wire [31:0]  ram_awaddr;
    wire         ram_wvalid;
    wire         ram_wready;
    wire [31:0]  ram_wdata;
    wire [3:0]   ram_wstrb;
    wire         ram_bvalid;
    wire         ram_bready;
    wire [1:0]   ram_bresp;
    wire         ram_arvalid;
    wire         ram_arready;
    wire [31:0]  ram_araddr;
    wire         ram_rvalid;
    wire         ram_rready;
    wire [31:0]  ram_rdata;
    wire [1:0]   ram_rresp;

    wire         gpio_awvalid;
    wire         gpio_awready;
    wire [31:0]  gpio_awaddr;
    wire         gpio_wvalid;
    wire         gpio_wready;
    wire [31:0]  gpio_wdata;
    wire [3:0]   gpio_wstrb;
    wire         gpio_bvalid;
    wire         gpio_bready;
    wire [1:0]   gpio_bresp;
    wire         gpio_arvalid;
    wire         gpio_arready;
    wire [31:0]  gpio_araddr;
    wire         gpio_rvalid;
    wire         gpio_rready;
    wire [31:0]  gpio_rdata;
    wire [1:0]   gpio_rresp;

    wire         tm_awvalid;
    wire         tm_awready;
    wire [31:0]  tm_awaddr;
    wire         tm_wvalid;
    wire         tm_wready;
    wire [31:0]  tm_wdata;
    wire [3:0]   tm_wstrb;
    wire         tm_bvalid;
    wire         tm_bready;
    wire [1:0]   tm_bresp;
    wire         tm_arvalid;
    wire         tm_arready;
    wire [31:0]  tm_araddr;
    wire         tm_rvalid;
    wire         tm_rready;
    wire [31:0]  tm_rdata;
    wire [1:0]   tm_rresp;

    // ---------------- CPU ----------------
    picorv32_axi u_cpu (
        .clk             (clk),
        .resetn          (rst_n),
        .trap            (),
        .mem_axi_awvalid (cpu_awvalid),
        .mem_axi_awready (cpu_awready),
        .mem_axi_awaddr  (cpu_awaddr),
        .mem_axi_wvalid  (cpu_wvalid),
        .mem_axi_wready  (cpu_wready),
        .mem_axi_wdata   (cpu_wdata),
        .mem_axi_wstrb   (cpu_wstrb),
        .mem_axi_bvalid  (cpu_bvalid),
        .mem_axi_bready  (cpu_bready),
        .mem_axi_arvalid (cpu_arvalid),
        .mem_axi_arready (cpu_arready),
        .mem_axi_araddr  (cpu_araddr),
        .mem_axi_rvalid  (cpu_rvalid),
        .mem_axi_rready  (cpu_rready),
        .mem_axi_rdata   (cpu_rdata),
        .mem_axi_awprot  (cpu_awprot),
        .mem_axi_arprot  (cpu_arprot),
        .irq             (32'b0),
        .eoi             (),
        .trace_valid     (),
        .trace_data      ()
    );

    // ---------------- interconnect ----------------
    axi4_lite_interconnect_m1s4 u_interconnect (
        .iCLK            (clk),
        .iRST            (rst_n),
        .m0_AWVALID (cpu_awvalid),
        .m0_AWREADY (cpu_awready),
        .m0_AWADDR  (cpu_awaddr),
        .m0_WVALID  (cpu_wvalid),
        .m0_WREADY  (cpu_wready),
        .m0_WDATA   (cpu_wdata),
        .m0_WSTRB   (cpu_wstrb),
        .m0_BVALID  (cpu_bvalid),
        .m0_BREADY  (cpu_bready),
        .m0_BRESP   (cpu_bresp),
        .m0_ARVALID (cpu_arvalid),
        .m0_ARREADY (cpu_arready),
        .m0_ARADDR  (cpu_araddr),
        .m0_RVALID  (cpu_rvalid),
        .m0_RREADY  (cpu_rready),
        .m0_RDATA   (cpu_rdata),
        .m0_RRESP   (cpu_rresp),
        .s0_AWVALID (rom_awvalid),
        .s0_AWREADY (rom_awready),
        .s0_AWADDR  (rom_awaddr),
        .s0_WVALID  (rom_wvalid),
        .s0_WREADY  (rom_wready),
        .s0_WDATA   (rom_wdata),
        .s0_WSTRB   (rom_wstrb),
        .s0_BVALID  (rom_bvalid),
        .s0_BREADY  (rom_bready),
        .s0_BRESP   (rom_bresp),
        .s0_ARVALID (rom_arvalid),
        .s0_ARREADY (rom_arready),
        .s0_ARADDR  (rom_araddr),
        .s0_RVALID  (rom_rvalid),
        .s0_RREADY  (rom_rready),
        .s0_RDATA   (rom_rdata),
        .s0_RRESP   (rom_rresp),
        .s1_AWVALID (ram_awvalid),
        .s1_AWREADY (ram_awready),
        .s1_AWADDR  (ram_awaddr),
        .s1_WVALID  (ram_wvalid),
        .s1_WREADY  (ram_wready),
        .s1_WDATA   (ram_wdata),
        .s1_WSTRB   (ram_wstrb),
        .s1_BVALID  (ram_bvalid),
        .s1_BREADY  (ram_bready),
        .s1_BRESP   (ram_bresp),
        .s1_ARVALID (ram_arvalid),
        .s1_ARREADY (ram_arready),
        .s1_ARADDR  (ram_araddr),
        .s1_RVALID  (ram_rvalid),
        .s1_RREADY  (ram_rready),
        .s1_RDATA   (ram_rdata),
        .s1_RRESP   (ram_rresp),
        .s2_AWVALID (gpio_awvalid),
        .s2_AWREADY (gpio_awready),
        .s2_AWADDR  (gpio_awaddr),
        .s2_WVALID  (gpio_wvalid),
        .s2_WREADY  (gpio_wready),
        .s2_WDATA   (gpio_wdata),
        .s2_WSTRB   (gpio_wstrb),
        .s2_BVALID  (gpio_bvalid),
        .s2_BREADY  (gpio_bready),
        .s2_BRESP   (gpio_bresp),
        .s2_ARVALID (gpio_arvalid),
        .s2_ARREADY (gpio_arready),
        .s2_ARADDR  (gpio_araddr),
        .s2_RVALID  (gpio_rvalid),
        .s2_RREADY  (gpio_rready),
        .s2_RDATA   (gpio_rdata),
        .s2_RRESP   (gpio_rresp),
        .s3_AWVALID (tm_awvalid),
        .s3_AWREADY (tm_awready),
        .s3_AWADDR  (tm_awaddr),
        .s3_WVALID  (tm_wvalid),
        .s3_WREADY  (tm_wready),
        .s3_WDATA   (tm_wdata),
        .s3_WSTRB   (tm_wstrb),
        .s3_BVALID  (tm_bvalid),
        .s3_BREADY  (tm_bready),
        .s3_BRESP   (tm_bresp),
        .s3_ARVALID (tm_arvalid),
        .s3_ARREADY (tm_arready),
        .s3_ARADDR  (tm_araddr),
        .s3_RVALID  (tm_rvalid),
        .s3_RREADY  (tm_rready),
        .s3_RDATA   (tm_rdata),
        .s3_RRESP   (tm_rresp)
    );

    // ---------------- peripheral ----------------
    axi_rom u_rom (
        .clk             (clk),
        .rst_n           (rst_n),
        .s_axi_awvalid   (rom_awvalid),
        .s_axi_awready   (rom_awready),
        .s_axi_wvalid    (rom_wvalid),
        .s_axi_wready    (rom_wready),
        .s_axi_bvalid    (rom_bvalid),
        .s_axi_bready    (rom_bready),
        .s_axi_bresp     (rom_bresp),
        .s_axi_arvalid   (rom_arvalid),
        .s_axi_arready   (rom_arready),
        .s_axi_araddr    (rom_araddr),
        .s_axi_rvalid    (rom_rvalid),
        .s_axi_rready    (rom_rready),
        .s_axi_rdata     (rom_rdata),
        .s_axi_rresp     (rom_rresp)
    );

    axi_ram u_ram (
        .clk             (clk),
        .rst_n           (rst_n),
        .s_axi_awvalid   (ram_awvalid),
        .s_axi_awready   (ram_awready),
        .s_axi_awaddr    (ram_awaddr),
        .s_axi_wvalid    (ram_wvalid),
        .s_axi_wready    (ram_wready),
        .s_axi_wdata     (ram_wdata),
        .s_axi_wstrb     (ram_wstrb),
        .s_axi_bvalid    (ram_bvalid),
        .s_axi_bready    (ram_bready),
        .s_axi_bresp     (ram_bresp),
        .s_axi_arvalid   (ram_arvalid),
        .s_axi_arready   (ram_arready),
        .s_axi_araddr    (ram_araddr),
        .s_axi_rvalid    (ram_rvalid),
        .s_axi_rready    (ram_rready),
        .s_axi_rdata     (ram_rdata),
        .s_axi_rresp     (ram_rresp)
    );

    axi_gpio u_gpio (
        .S_AXI_ACLK      (clk),
        .S_AXI_ARESETN   (rst_n),
        .S_AXI_AWVALID   (gpio_awvalid),
        .S_AXI_AWREADY   (gpio_awready),
        .S_AXI_AWADDR    (gpio_awaddr),
        .S_AXI_WVALID    (gpio_wvalid),
        .S_AXI_WREADY    (gpio_wready),
        .S_AXI_WDATA     (gpio_wdata),
        .S_AXI_WSTRB     (gpio_wstrb),
        .S_AXI_BVALID    (gpio_bvalid),
        .S_AXI_BREADY    (gpio_bready),
        .S_AXI_BRESP     (gpio_bresp),
        .S_AXI_ARVALID   (gpio_arvalid),
        .S_AXI_ARREADY   (gpio_arready),
        .S_AXI_ARADDR    (gpio_araddr),
        .S_AXI_RVALID    (gpio_rvalid),
        .S_AXI_RREADY    (gpio_rready),
        .S_AXI_RDATA     (gpio_rdata),
        .S_AXI_RRESP     (gpio_rresp),
        .gpio            (gpio),
        .gpio_dir        ()
    );

    axi_tm1638 #(
        .WRITE_HOLD      (TM_WRITE_HOLD),
        .CLK_HALF        (TM_CLK_HALF)
    ) u_tm1638 (
        .clk             (clk),
        .rst_n           (rst_n),
        .s_axi_awvalid   (tm_awvalid),
        .s_axi_awready   (tm_awready),
        .s_axi_awaddr    (tm_awaddr),
        .s_axi_wvalid    (tm_wvalid),
        .s_axi_wready    (tm_wready),
        .s_axi_wdata     (tm_wdata),
        .s_axi_wstrb     (tm_wstrb),
        .s_axi_bvalid    (tm_bvalid),
        .s_axi_bready    (tm_bready),
        .s_axi_bresp     (tm_bresp),
        .s_axi_arvalid   (tm_arvalid),
        .s_axi_arready   (tm_arready),
        .s_axi_araddr    (tm_araddr),
        .s_axi_rvalid    (tm_rvalid),
        .s_axi_rready    (tm_rready),
        .s_axi_rdata     (tm_rdata),
        .s_axi_rresp     (tm_rresp),
        .tm_stb          (tm_stb),
        .tm_clk          (tm_clk),
        .tm_dio          (tm_dio)
    );

endmodule
