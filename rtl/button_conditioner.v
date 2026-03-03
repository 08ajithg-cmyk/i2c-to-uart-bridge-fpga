`timescale 1ns / 1ps

module button_conditioner (
    input  wire clk,
    input  wire rst,
    input  wire btn_in,
    output wire btn_pulse
);
    // 1. Double-flop synchronizer
    reg btn_sync_0, btn_sync_1;
    always @(posedge clk) begin
        if (rst) begin
            btn_sync_0 <= 1'b0;
            btn_sync_1 <= 1'b0;
        end else begin
            btn_sync_0 <= btn_in;
            btn_sync_1 <= btn_sync_0;
        end
    end

    // 2. 21 ms hardware debouncer (~2.1M cycles at 100 MHz)
    reg [20:0] counter;
    reg        btn_debounced;
    always @(posedge clk) begin
        if (rst) begin
            counter       <= 21'd0;
            btn_debounced <= 1'b0;
        end else begin
            if (btn_sync_1 != btn_debounced) begin
                counter <= counter + 21'd1;
                if (counter == 21'h1FFFFF) begin
                    btn_debounced <= btn_sync_1;
                    counter       <= 21'd0;
                end
            end else begin
                counter <= 21'd0;
            end
        end
    end

    // 3. Rising-edge one-shot pulse detector
    reg btn_debounced_delay;
    always @(posedge clk) begin
        if (rst) begin
            btn_debounced_delay <= 1'b0;
        end else begin
            btn_debounced_delay <= btn_debounced;
        end
    end

    assign btn_pulse = btn_debounced & ~btn_debounced_delay;
endmodule
