`timescale 1ns / 1ps

module async_fifo #(
    parameter DATA_WIDTH = 8,
    parameter ADDR_WIDTH = 4
) (
    input  wire                  w_clk,
    input  wire                  w_rst,
    input  wire                  w_en,
    input  wire [DATA_WIDTH-1:0] w_data,
    output reg                   w_full,

    input  wire                  r_clk,
    input  wire                  r_rst,
    input  wire                  r_en,
    output wire [DATA_WIDTH-1:0] r_data,
    output reg                   r_empty
);
    // Dual-port FIFO storage array
    reg [DATA_WIDTH-1:0] mem [(1<<ADDR_WIDTH)-1:0];

    // Binary and Gray-coded pointers
    reg [ADDR_WIDTH:0] w_bin, r_bin;
    reg [ADDR_WIDTH:0] w_gray, r_gray;

    // 2-stage cross-domain pointer synchronizers
    reg [ADDR_WIDTH:0] wq1_rptr, wq2_rptr; // Read pointer synced to w_clk
    reg [ADDR_WIDTH:0] rq1_wptr, rq2_wptr; // Write pointer synced to r_clk

    wire [ADDR_WIDTH:0] w_bin_next, w_gray_next;
    wire [ADDR_WIDTH:0] r_bin_next, r_gray_next;

    // 1. Memory write and combinational read
    always @(posedge w_clk) begin
        if (w_en && !w_full) begin
            mem[w_bin[ADDR_WIDTH-1:0]] <= w_data;
        end
    end
    assign r_data = mem[r_bin[ADDR_WIDTH-1:0]];

    // 2. Write pointer logic (binary + Gray)
    always @(posedge w_clk) begin
        if (w_rst) begin
            w_bin  <= 0;
            w_gray <= 0;
        end else begin
            w_bin  <= w_bin_next;
            w_gray <= w_gray_next;
        end
    end
    assign w_bin_next  = w_bin + (w_en & ~w_full);
    assign w_gray_next = (w_bin_next >> 1) ^ w_bin_next;

    // 3. Read pointer logic (binary + Gray)
    always @(posedge r_clk) begin
        if (r_rst) begin
            r_bin  <= 0;
            r_gray <= 0;
        end else begin
            r_bin  <= r_bin_next;
            r_gray <= r_gray_next;
        end
    end
    assign r_bin_next  = r_bin + (r_en & ~r_empty);
    assign r_gray_next = (r_bin_next >> 1) ^ r_bin_next;

    // 4. Cross-domain Gray pointer synchronizers
    always @(posedge w_clk) begin
        if (w_rst) {wq2_rptr, wq1_rptr} <= 0;
        else       {wq2_rptr, wq1_rptr} <= {wq1_rptr, r_gray};
    end

    always @(posedge r_clk) begin
        if (r_rst) {rq2_wptr, rq1_wptr} <= 0;
        else       {rq2_wptr, rq1_wptr} <= {rq1_wptr, w_gray};
    end

    // 5. Full and Empty flag generation
    always @(posedge r_clk) begin
        if (r_rst) r_empty <= 1'b1;
        else       r_empty <= (r_gray_next == rq2_wptr);
    end

    always @(posedge w_clk) begin
        if (w_rst) w_full <= 1'b0;
        else       w_full <= (w_gray_next == {~wq2_rptr[ADDR_WIDTH:ADDR_WIDTH-1], wq2_rptr[ADDR_WIDTH-2:0]});
    end
endmodule
