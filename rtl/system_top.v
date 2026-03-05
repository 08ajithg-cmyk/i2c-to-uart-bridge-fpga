`timescale 1ns / 1ps

module system_top (
    input  wire sys_clk, // 100 MHz system clock
    input  wire rst,     // Active-high reset
    input  wire scl,     // I2C clock from external master
    inout  wire sda,     // I2C open-drain data line
    output wire o_TX     // UART transmit output to host PC
);
    wire [7:0] i2c_data_out;
    wire       i2c_w_en;

    wire       fifo_full, fifo_empty;
    wire [7:0] uart_data_in;
    wire       uart_r_en;

    // 1. I2C Slave Receiver
    i2c_slave #(
        .MY_ADDR(7'h3C)
    ) i2c_inst (
        .clk   (sys_clk),
        .rst   (rst),
        .scl   (scl),
        .sda   (sda),
        .w_data(i2c_data_out),
        .w_en  (i2c_w_en)
    );

    // 2. Asynchronous FIFO Buffer
    async_fifo #(
        .DATA_WIDTH(8),
        .ADDR_WIDTH(4)
    ) fifo_inst (
        .w_clk  (sys_clk),
        .w_rst  (rst),
        .w_en   (i2c_w_en),
        .w_data (i2c_data_out),
        .w_full (fifo_full),

        .r_clk  (sys_clk),
        .r_rst  (rst),
        .r_en   (uart_r_en),
        .r_data (uart_data_in),
        .r_empty(fifo_empty)
    );

    // 3. UART Transmitter (9600 baud at 100 MHz)
    uart_tx #(
        .CLKS_PER_BIT(10416)
    ) uart_inst (
        .clk    (sys_clk),
        .rst    (rst),
        .data_in(uart_data_in),
        .empty  (fifo_empty),
        .o_TX   (o_TX),
        .RE     (uart_r_en)
    );
endmodule
