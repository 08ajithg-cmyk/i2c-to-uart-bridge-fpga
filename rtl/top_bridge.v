`timescale 1ns / 1ps

module top_bridge (
    input  wire       sys_clk,  // 100 MHz clock from Arty A7-100T
    input  wire       rst,      // Active-high reset (BTN0)
    input  wire       btn_send, // Raw physical send button (BTN1)
    input  wire [3:0] sw,       // 4 slide switches (SW0-SW3)
    output wire       o_TX      // On-board USB-UART TX pin to PC
);
    // 1. Condition physical button input into a single-cycle pulse
    wire clean_btn_pulse;
    button_conditioner btn_fix (
        .clk      (sys_clk),
        .rst      (rst),
        .btn_in   (btn_send),
        .btn_pulse(clean_btn_pulse)
    );

    // 2. Map 4-bit switch state to printable ASCII ('A' = 8'h41 through 'P' = 8'h50)
    //    Use 8'h30 + sw for digits ('0'-'?') or (sw == 4'b1111) ? 8'hA5 : (8'h30 + sw) for 0xA5 test
    wire [7:0] switch_data = 8'h41 + sw;

    // 3. FIFO connections
    wire       fifo_full, fifo_empty;
    wire [7:0] uart_data;
    wire       uart_read_en;

    // 4. Asynchronous FIFO instance
    async_fifo #(
        .DATA_WIDTH(8),
        .ADDR_WIDTH(4)
    ) fifo_inst (
        .w_clk  (sys_clk),
        .w_rst  (rst),
        .w_en   (clean_btn_pulse),
        .w_data (switch_data),
        .w_full (fifo_full),

        .r_clk  (sys_clk),
        .r_rst  (rst),
        .r_en   (uart_read_en),
        .r_data (uart_data),
        .r_empty(fifo_empty)
    );

    // 5. UART Transmitter (9600 baud at 100 MHz -> 10416 cycles/bit)
    uart_tx #(
        .CLKS_PER_BIT(10416)
    ) uart_inst (
        .clk    (sys_clk),
        .rst    (rst),
        .data_in(uart_data),
        .empty  (fifo_empty),
        .o_TX   (o_TX),
        .RE     (uart_read_en)
    );
endmodule
