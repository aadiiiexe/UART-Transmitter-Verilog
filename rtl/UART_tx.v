`timescale 1ns / 1ps

module UART_tx #(
    parameter CLKS_PER_BIT = 2604
)(
    input  wire       clk,
    input  wire       rst,
    input  wire       tx_start,
    input  wire [7:0] data_in,
    output reg        tx,
    output wire       tx_busy,
    output wire       tx_done
);

    localparam IDLE  = 2'b00;
    localparam START = 2'b01;
    localparam DATA  = 2'b10;
    localparam STOP  = 2'b11;

    reg [1:0] state, next_state;
    reg [7:0] shift_reg;
    reg [11:0] baud_counter;
    reg [2:0] bit_counter;

    // State register
    always @(posedge clk or posedge rst) begin
        if (rst)
            state <= IDLE;
        else
            state <= next_state;
    end

    // Next-state logic
    always @(*) begin
        next_state = state;

        case (state)
            IDLE: begin
                if (tx_start)
                    next_state = START;
            end

            START: begin
                if (baud_counter == CLKS_PER_BIT - 1)
                    next_state = DATA;
            end

            DATA: begin
                if (baud_counter == CLKS_PER_BIT - 1) begin
                    if (bit_counter == 3'd7)
                        next_state = STOP;
                end
            end

            STOP: begin
                if (baud_counter == CLKS_PER_BIT - 1)
                    next_state = IDLE;
            end

            default: next_state = IDLE;
        endcase
    end

    // Baud-rate counter: counts one complete bit period.
    always @(posedge clk or posedge rst) begin
        if (rst)
            baud_counter <= 12'd0;
        else if ((state == IDLE) || (baud_counter == CLKS_PER_BIT - 1))
            baud_counter <= 12'd0;
        else
            baud_counter <= baud_counter + 1'b1;
    end

    // Counts the eight transmitted data bits.
    always @(posedge clk or posedge rst) begin
        if (rst)
            bit_counter <= 3'd0;
        else if (state == IDLE)
            bit_counter <= 3'd0;
        else if ((state == DATA) && (baud_counter == CLKS_PER_BIT - 1))
            bit_counter <= bit_counter + 1'b1;
    end

    // Loads the parallel byte, then shifts right to transmit LSB first.
    always @(posedge clk or posedge rst) begin
        if (rst)
            shift_reg <= 8'b0;
        else if ((state == IDLE) && tx_start)
            shift_reg <= data_in;
        else if ((state == DATA) && (baud_counter == CLKS_PER_BIT - 1))
            shift_reg <= shift_reg >> 1;
    end

    // UART TX line: idle high, start low, data LSB first, stop high.
    always @(*) begin
        case (state)
            IDLE:  tx = 1'b1;
            START: tx = 1'b0;
            DATA:  tx = shift_reg[0];
            STOP:  tx = 1'b1;
            default: tx = 1'b1;
        endcase
    end

    assign tx_busy = (state != IDLE);
    assign tx_done = (state == STOP) && (baud_counter == CLKS_PER_BIT - 1);

endmodule
