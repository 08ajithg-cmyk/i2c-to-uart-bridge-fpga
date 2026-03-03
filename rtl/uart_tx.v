`timescale 1ns / 1ps

module uart_tx #(
    parameter CLKS_PER_BIT = 10416 // 100 MHz / 9600 baud
) (
    input  wire       clk,
    input  wire       rst,
    input  wire [7:0] data_in,
    input  wire       empty,
    output reg        o_TX,
    output reg        RE
);
    localparam IDLE    = 3'b000;
    localparam START   = 3'b001;
    localparam DATA    = 3'b010;
    localparam STOP    = 3'b011;
    localparam CLEANUP = 3'b100;

    reg [2:0]  state;
    reg [13:0] clk_count;
    reg [2:0]  bit_index;
    reg [7:0]  tx_data;

    always @(posedge clk) begin
        if (rst) begin
            state     <= IDLE;
            o_TX      <= 1'b1;
            RE        <= 1'b0;
            clk_count <= 14'd0;
            bit_index <= 3'd0;
            tx_data   <= 8'd0;
        end else begin
            case (state)
                IDLE: begin
                    o_TX      <= 1'b1;
                    clk_count <= 14'd0;
                    bit_index <= 3'd0;
                    if (empty == 1'b0) begin
                        RE      <= 1'b1; // Pop byte from FIFO
                        tx_data <= data_in;
                        state   <= START;
                    end else begin
                        RE <= 1'b0;
                    end
                end

                START: begin
                    RE   <= 1'b0;
                    o_TX <= 1'b0; // Start bit (low)
                    if (clk_count < CLKS_PER_BIT - 1) begin
                        clk_count <= clk_count + 14'd1;
                    end else begin
                        clk_count <= 14'd0;
                        state     <= DATA;
                    end
                end

                DATA: begin
                    o_TX <= tx_data[bit_index]; // Transmit LSB first
                    if (clk_count < CLKS_PER_BIT - 1) begin
                        clk_count <= clk_count + 14'd1;
                    end else begin
                        clk_count <= 14'd0;
                        if (bit_index < 3'd7) begin
                            bit_index <= bit_index + 3'd1;
                        end else begin
                            bit_index <= 3'd0;
                            state     <= STOP;
                        end
                    end
                end

                STOP: begin
                    o_TX <= 1'b1; // Stop bit (high)
                    if (clk_count < CLKS_PER_BIT - 1) begin
                        clk_count <= clk_count + 14'd1;
                    end else begin
                        clk_count <= 14'd0;
                        state     <= CLEANUP;
                    end
                end

                CLEANUP: begin
                    state <= IDLE;
                end

                default: state <= IDLE;
            endcase
        end
    end
endmodule
