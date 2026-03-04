`timescale 1ns / 1ps

module i2c_slave_tb;
    reg        clk;
    reg        rst;
    reg        scl;
    reg        sda_in;
    wire       sda;
    wire [7:0] w_data;
    wire       w_en;

    // Open-drain SDA modeling with pull-up resistor
    assign sda = sda_in ? 1'bz : 1'b0;
    pullup(sda);

    i2c_slave #(
        .MY_ADDR(7'h3C)
    ) uut (
        .clk   (clk),
        .rst   (rst),
        .scl   (scl),
        .sda   (sda),
        .w_data(w_data),
        .w_en  (w_en)
    );

    always #5 clk = ~clk; // 100 MHz system clock

    task send_bit(input bit_val);
        begin
            sda_in = bit_val;
            #1000 scl = 1'b1;
            #1000 scl = 1'b0;
        end
    endtask

    initial begin
        clk = 1'b0; rst = 1'b1; scl = 1'b1; sda_in = 1'b1;
        #100 rst = 1'b0;
        #1000;

        // 1. START condition
        sda_in = 1'b0;
        #1000 scl = 1'b0;

        // 2. Send address (7'h3C) + Write bit (0) = 8'h78
        send_bit(0); send_bit(1); send_bit(1); send_bit(1);
        send_bit(1); send_bit(0); send_bit(0); send_bit(0);

        // 3. Release SDA for slave ACK
        sda_in = 1'b1;
        #1000 scl = 1'b1;
        #1000 scl = 1'b0;

        // 4. Send data byte (8'hAB)
        send_bit(1); send_bit(0); send_bit(1); send_bit(0);
        send_bit(1); send_bit(0); send_bit(1); send_bit(1);

        // 5. Release SDA for data ACK
        sda_in = 1'b1;
        #1000 scl = 1'b1;
        #1000 scl = 1'b0;

        // 6. STOP condition
        sda_in = 1'b0;
        #1000 scl = 1'b1;
        #1000 sda_in = 1'b1;

        #2000 $finish;
    end
endmodule
