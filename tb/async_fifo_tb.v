`timescale 1ns / 1ps

module async_fifo_tb;
    // Write domain
    reg        w_clk, w_rst, w_en;
    reg  [7:0] w_data;
    wire       w_full;

    // Read domain
    reg        r_clk, r_rst, r_en;
    wire [7:0] r_data;
    wire       r_empty;

    async_fifo #(
        .DATA_WIDTH(8),
        .ADDR_WIDTH(4)
    ) uut (
        .w_clk  (w_clk),
        .w_rst  (w_rst),
        .w_en   (w_en),
        .w_data (w_data),
        .w_full (w_full),
        .r_clk  (r_clk),
        .r_rst  (r_rst),
        .r_en   (r_en),
        .r_data (r_data),
        .r_empty(r_empty)
    );

    // Asynchronous write (25 MHz) and read (100 MHz) clocks
    always #20 w_clk = ~w_clk;
    always #5  r_clk = ~r_clk;

    initial begin
        w_clk = 0; r_clk = 0;
        w_rst = 1; r_rst = 1;
        w_en  = 0; r_en  = 0;
        w_data = 8'h00;

        #100;
        w_rst = 0; r_rst = 0;
        #100;

        // Write burst in slow clock domain
        @(posedge w_clk) begin w_en <= 1'b1; w_data <= 8'hA1; end
        @(posedge w_clk) begin w_en <= 1'b1; w_data <= 8'hB2; end
        @(posedge w_clk) begin w_en <= 1'b1; w_data <= 8'hC3; end
        @(posedge w_clk) begin w_en <= 1'b0; end

        // Allow Gray pointers to synchronize across domains
        #200;

        // Read burst in fast clock domain
        @(posedge r_clk) r_en <= 1'b1;
        @(posedge r_clk) r_en <= 1'b1;
        @(posedge r_clk) r_en <= 1'b1;
        @(posedge r_clk) r_en <= 1'b0;

        #200;
        $finish;
    end
endmodule
