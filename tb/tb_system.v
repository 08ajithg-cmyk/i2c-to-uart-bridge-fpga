`timescale 1ns / 1ps

module tb_system;
    reg  sys_clk;
    reg  rst;
    reg  scl;
    reg  sda_drive;

    wire sda;
    wire o_TX;

    // Open-drain I2C bus modeling
    assign sda = (sda_drive === 1'b0) ? 1'b0 : 1'bz;
    pullup(sda);

    system_top uut (
        .sys_clk(sys_clk),
        .rst    (rst),
        .scl    (scl),
        .sda    (sda),
        .o_TX   (o_TX)
    );

    // 100 MHz system clock (10 ns period)
    always #5 sys_clk = ~sys_clk;

    task i2c_start;
        begin
            sda_drive = 1'b0;
            #5000;
            scl = 1'b0;
            #5000;
        end
    endtask

    task i2c_stop;
        begin
            sda_drive = 1'b0;
            #5000;
            scl = 1'b1;
            #5000;
            sda_drive = 1'b1;
            #5000;
        end
    endtask

    task i2c_write_byte;
        input [7:0] data;
        integer i;
        begin
            for (i = 7; i >= 0; i = i - 1) begin
                sda_drive = data[i];
                #5000;
                scl = 1'b1;
                #10000;
                scl = 1'b0;
                #5000;
            end

            // Release SDA for slave ACK
            sda_drive = 1'bz;
            #5000;
            scl = 1'b1;
            #10000;
            scl = 1'b0;
            #5000;
            sda_drive = 1'b1;
        end
    endtask

    initial begin
        sys_clk   = 1'b0;
        rst       = 1'b1;
        scl       = 1'b1;
        sda_drive = 1'b1;

        #100;
        rst = 1'b0;
        #1000;

        $display("--- SIMULATION START ---");

        // 1. START condition
        i2c_start();

        // 2. Slave Address (7'h3C) + Write bit (0) = 8'h78
        $display("Sending Slave Address: 0x78");
        i2c_write_byte(8'h78);

        // 3. Data payload: 8'hA5 (1010_0101)
        $display("Sending Data Payload: 0xA5");
        i2c_write_byte(8'hA5);

        // 4. STOP condition
        i2c_stop();
        $display("I2C transmission complete. Waiting for UART TX...");

        // 5. Wait 2 ms for full 9600-baud UART frame (~1.04 ms)
        #2000000;

        $display("--- SIMULATION COMPLETE ---");
        $finish;
    end
endmodule
