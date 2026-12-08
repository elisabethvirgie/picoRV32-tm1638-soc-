// ============================================================================
// Student : Elisabeth Virginia Putri Harmadianti
// File    : axi_ram_tb.v
// Project : PicoRV32 SoC with AXI4-Lite and TM1638
// Note    : Header/documentation pass; functional RTL is retained.
// ============================================================================

// Testbench unit axi_ram (firmware.hex tidak memakai RAM, jadi diuji terpisah)
`timescale 1ns / 1ps

module axi_ram_tb;
    reg         clk = 0, rst_n = 0;
    reg         awvalid = 0, wvalid = 0, bready = 0, arvalid = 0, rready = 0;
    reg  [31:0] awaddr = 0, wdata = 0, araddr = 0;
    reg  [3:0]  wstrb = 0;
    wire        awready, wready, bvalid, arready, rvalid;
    wire [31:0] rdata;
    wire [1:0]  bresp, rresp;
    integer     errors = 0, k;

    always #5 clk = ~clk;

    axi_ram dut (
        .clk(clk), .rst_n(rst_n),
        .s_axi_awvalid(awvalid), .s_axi_awready(awready), .s_axi_awaddr(awaddr),
        .s_axi_wvalid(wvalid), .s_axi_wready(wready), .s_axi_wdata(wdata), .s_axi_wstrb(wstrb),
        .s_axi_bvalid(bvalid), .s_axi_bready(bready), .s_axi_bresp(bresp),
        .s_axi_arvalid(arvalid), .s_axi_arready(arready), .s_axi_araddr(araddr),
        .s_axi_rvalid(rvalid), .s_axi_rready(rready), .s_axi_rdata(rdata), .s_axi_rresp(rresp)
    );

    task write(input [31:0] a, input [31:0] d, input [3:0] s);
        begin
            @(negedge clk);
            awaddr = a; wdata = d; wstrb = s; awvalid = 1; wvalid = 1; bready = 1;
            @(posedge clk); while (!(awready && wready)) @(posedge clk);
            @(negedge clk); awvalid = 0; wvalid = 0;
            while (!bvalid) @(negedge clk);
            @(negedge clk); bready = 0;
        end
    endtask

    task read_check(input [31:0] a, input [31:0] expected);
        begin
            @(negedge clk);
            araddr = a; arvalid = 1; rready = 1;
            @(posedge clk); while (!arready) @(posedge clk);
            @(negedge clk); arvalid = 0;
            while (!rvalid) @(negedge clk);
            if (rdata !== expected) begin
                errors = errors + 1;
                $display("SALAH: alamat %h terbaca %h, seharusnya %h", a, rdata, expected);
            end
            @(negedge clk); rready = 0;
        end
    endtask

    initial begin
        repeat (4) @(negedge clk);
        rst_n = 1;
        for (k = 0; k < 512; k = k + 1) write(4*k, 32'hA5000000 + k, 4'hF);
        for (k = 0; k < 512; k = k + 1) read_check(4*k, 32'hA5000000 + k);
        write(32'h10, 32'h11223344, 4'b0101);       // hanya byte 0 dan 2
        read_check(32'h10, 32'hA5220044);
        if (errors != 0) begin
            $display("FAIL");
            $fatal(1);
        end
        $display("PASS (axi_ram)");
        $finish;
    end

    initial begin
        #200000 $display("FAIL: timeout");
        $fatal(1);
    end
endmodule
