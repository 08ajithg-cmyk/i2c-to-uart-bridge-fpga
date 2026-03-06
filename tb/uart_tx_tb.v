`timescale 1ns / 1ps

module uart_tx_tb;
    reg        clk;
    reg        rst;
    reg  [7:0] data_in;
    reg        empty;
    wire       o_TX;
    wire       RE;

    // Accelerated baud divisor (10 cycles/bit) for fast behavioral simulation
    uart_tx #(
        .CLKS_PER_BIT(10)
    ) uut (
        .clk    (clk),
        .rst    (rst),
        .data_in(data_in),
        .empty  (empty),
        .o_TX   (o_TX),
        .RE     (RE)
    );

    always #5 clk = ~clk; // 100 MHz system clock

    initial begin
        clk = 1'b0; rst = 1'b1; empty = 1'b1; data_in = 8'h00;
        #100;
        rst = 1'b0;
        #100;

        // Test Case 1: Transmit 0xAB
        data_in = 8'hAB;
        empty   = 1'b0;
        wait (RE == 1'b1);
        empty   = 1'b1;
        #100;

        // Test Case 2: Transmit 0x55
        data_in = 8'h55;
        empty   = 1'b0;
        wait (RE == 1'b1);
        empty   = 1'b1;

        #500;
        $finish;
    end
endmodule
