`timescale 1ns / 1ps

module i2c_slave #(
    parameter MY_ADDR = 7'h3C
) (
    input  wire       clk,    // 100 MHz system clock (fast oversampling)
    input  wire       rst,
    input  wire       scl,    // I2C clock from external master
    inout  wire       sda,    // I2C open-drain data line
    output reg  [7:0] w_data, // 8-bit extracted byte to FIFO
    output reg        w_en    // Single-cycle write enable pulse to FIFO
);
    // I2C FSM states
    localparam IDLE      = 3'd0;
    localparam GET_ADDR  = 3'd1;
    localparam ACK_ADDR  = 3'd2;
    localparam GET_DATA  = 3'd3;
    localparam ACK_DATA  = 3'd4;
    localparam STOP_WAIT = 3'd5;

    reg [2:0] state;
    reg [7:0] shift_reg;
    reg [3:0] bit_count;

    // 3-stage oversampling synchronizers for safe edge detection
    reg [2:0] sda_sync;
    reg [2:0] scl_sync;

    always @(posedge clk) begin
        if (rst) begin
            sda_sync <= 3'b111;
            scl_sync <= 3'b111;
        end else begin
            sda_sync <= {sda_sync[1:0], sda};
            scl_sync <= {scl_sync[1:0], scl};
        end
    end

    wire sda_falling = (sda_sync[2:1] == 2'b10);
    wire sda_rising  = (sda_sync[2:1] == 2'b01);
    wire scl_high    = (scl_sync[1]   == 1'b1);
    wire scl_rising  = (scl_sync[2:1] == 2'b01);
    wire scl_falling = (scl_sync[2:1] == 2'b10);

    // START: SDA falls while SCL is high; STOP: SDA rises while SCL is high
    wire start_det = sda_falling & scl_high;
    wire stop_det  = sda_rising  & scl_high;

    // Open-drain SDA output control
    reg sda_out_en;
    assign sda = sda_out_en ? 1'b0 : 1'bz;

    // Main I2C Slave FSM
    always @(posedge clk) begin
        if (rst) begin
            state      <= IDLE;
            sda_out_en <= 1'b0;
            w_en       <= 1'b0;
            bit_count  <= 4'd0;
            w_data     <= 8'd0;
            shift_reg  <= 8'd0;
        end else begin
            w_en <= 1'b0;

            if (start_det) begin
                state      <= GET_ADDR;
                bit_count  <= 4'd0;
                sda_out_en <= 1'b0;
            end else if (stop_det) begin
                state      <= IDLE;
                sda_out_en <= 1'b0;
            end else begin
                case (state)
                    IDLE: begin
                        sda_out_en <= 1'b0;
                    end

                    GET_ADDR: begin
                        if (scl_rising) begin
                            shift_reg <= {shift_reg[6:0], sda_sync[1]};
                            bit_count <= bit_count + 4'd1;
                            if (bit_count == 4'd7) begin
                                state <= ACK_ADDR;
                            end
                        end
                    end

                    ACK_ADDR: begin
                        if (scl_falling) begin
                            if (shift_reg[7:1] == MY_ADDR) begin
                                sda_out_en <= 1'b1; // Drive ACK low
                            end else begin
                                state <= IDLE;
                            end
                        end else if (scl_rising) begin
                            state     <= GET_DATA;
                            bit_count <= 4'd0;
                        end
                    end

                    GET_DATA: begin
                        if (scl_falling) begin
                            sda_out_en <= 1'b0; // Release SDA for incoming data
                        end else if (scl_rising) begin
                            shift_reg <= {shift_reg[6:0], sda_sync[1]};
                            bit_count <= bit_count + 4'd1;
                            if (bit_count == 4'd7) begin
                                state <= ACK_DATA;
                            end
                        end
                    end

                    ACK_DATA: begin
                        if (scl_falling) begin
                            sda_out_en <= 1'b1; // Drive ACK low for received byte
                            w_data     <= shift_reg;
                            w_en       <= 1'b1; // Pulse FIFO write enable
                        end else if (scl_rising) begin
                            state <= STOP_WAIT;
                        end
                    end

                    STOP_WAIT: begin
                        if (scl_falling) begin
                            sda_out_en <= 1'b0; // Release SDA and await STOP
                        end
                    end

                    default: state <= IDLE;
                endcase
            end
        end
    end
endmodule
