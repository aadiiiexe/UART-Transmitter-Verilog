`timescale 1ns / 1ps

module UART_tx_tb;
    reg clk;
    reg rst;
    reg tx_start;
    reg [7:0] data_in;

    wire tx;
    wire tx_busy;
    wire tx_done;

    integer errors;
    integer tests;

    // CLKS_PER_BIT is shortened to 4 for fast simulation.
    UART_tx #(.CLKS_PER_BIT(4)) dut (
        .clk(clk),
        .rst(rst),
        .tx_start(tx_start),
        .data_in(data_in),
        .tx(tx),
        .tx_busy(tx_busy),
        .tx_done(tx_done)
    );

    // 100 MHz simulation clock (10 ns period).
    initial begin
        clk = 1'b0;
        forever #5 clk = ~clk;
    end

    task send_byte;
        input [7:0] data;
        integer i;
        begin
            @(negedge clk);
            data_in = data;
            tx_start = 1'b1;

            @(negedge clk);
            tx_start = 1'b0;

            wait (dut.state == 2'b01);

            // Sample the start bit near its midpoint.
            repeat (2) @(posedge clk);
            #1;
            if (tx !== 1'b0) begin
                $display("ERROR: Start bit incorrect for %h", data);
                errors = errors + 1;
            end

            // Sample each data bit, least-significant bit first.
            for (i = 0; i < 8; i = i + 1) begin
                repeat (4) @(posedge clk);
                #1;
                if (tx !== data[i]) begin
                    $display("ERROR: Data bit %0d incorrect for %h", i, data);
                    errors = errors + 1;
                end
            end

            // Sample the stop bit.
            repeat (4) @(posedge clk);
            #1;
            if (tx !== 1'b1) begin
                $display("ERROR: Stop bit incorrect for %h", data);
                errors = errors + 1;
            end

            wait (tx_done == 1'b1);
            tests = tests + 1;
            $display("Test %0d: DATA=%h | Transmission checked", tests, data);
            @(negedge clk);
        end
    endtask

    initial begin
        errors = 0;
        tests = 0;
        rst = 1'b1;
        tx_start = 1'b0;
        data_in = 8'h00;

        repeat (2) @(negedge clk);
        rst = 1'b0;

        send_byte(8'h55);
        send_byte(8'hAA);
        send_byte(8'h00);
        send_byte(8'hFF);
        send_byte(8'h41);

        $display("--------------------------------");
        $display("Tests completed: %0d", tests);
        $display("Errors: %0d", errors);

        if (errors == 0)
            $display("ALL TESTS PASSED!");
        else
            $display("TESTS FAILED!");

        $display("--------------------------------");
        #20;
        $finish;
    end
endmodule
