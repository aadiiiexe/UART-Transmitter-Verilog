module UART_rx #(parameter CLKS_PER_BIT = 2604)(
    input wire rx,
    input wire clk,
    input wire rst,
    output reg [7:0] rx_data,
    output reg rx_done,
    output reg framing_error
);

    // Two-flop synchronizer
    reg rx_meta;
    reg rx_sync;

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            rx_meta <= 1'b1;
            rx_sync <= 1'b1;
        end else begin
            rx_meta <= rx;
            rx_sync <= rx_meta;
        end
    end

    // Falling-edge detector
    reg rx_sync_d;
    wire start_edge;

    always @(posedge clk or posedge rst) begin
        if (rst)
            rx_sync_d <= 1'b1;
        else
            rx_sync_d <= rx_sync;
    end

    assign start_edge = rx_sync_d & ~rx_sync;

    // FSM states
    localparam IDLE  = 2'b00,
               START = 2'b01,
               DATA  = 2'b10,
               STOP  = 2'b11;

    reg [1:0] state;
    reg [1:0] next_state;

    always @(posedge clk or posedge rst) begin
        if (rst)
            state <= IDLE;
        else
            state <= next_state;
    end

    always @(*) begin
        next_state = state;
        case (state)
            IDLE: begin
                if (start_edge)
                    next_state = START;
                else
                    next_state = IDLE;
            end

            START: begin
                if (baud_counter == (CLKS_PER_BIT/2)-1) begin
                    if (rx_sync == 1'b0)
                        next_state = DATA;
                    else
                        next_state = IDLE;
                end
            end

            DATA: begin
                if ((baud_counter == CLKS_PER_BIT-1) &&
                    (bit_counter == 7))
                    next_state = STOP;
                else
                    next_state = DATA;
            end

            STOP: begin
                if (baud_counter == CLKS_PER_BIT-1)
                    next_state = IDLE;
            end

            default: next_state = IDLE;
        endcase
    end

    // Baud counter
    reg [11:0] baud_counter;

    always @(posedge clk or posedge rst) begin
        if (rst)
            baud_counter <= 12'd0;
        else if (state == IDLE)
            baud_counter <= 12'd0;
        else if (
            ((state == START) &&
             (baud_counter == (CLKS_PER_BIT/2)-1)) ||
            (((state == DATA) || (state == STOP)) &&
             (baud_counter == CLKS_PER_BIT-1))
        )
            baud_counter <= 12'd0;
        else
            baud_counter <= baud_counter + 1'b1;
    end

    // Bit counter
    reg [2:0] bit_counter;

    always @(posedge clk or posedge rst) begin
        if (rst)
            bit_counter <= 3'd0;
        else if (state == IDLE)
            bit_counter <= 3'd0;
        else if ((state == DATA) &&
                 (baud_counter == CLKS_PER_BIT-1))
            bit_counter <= bit_counter + 1'b1;
    end

    // Receive register
    reg [7:0] rx_shift_reg;

    always @(posedge clk or posedge rst) begin
        if (rst)
            rx_shift_reg <= 8'b0;
        else if ((state == DATA) &&
                 (baud_counter == CLKS_PER_BIT-1))
            rx_shift_reg[bit_counter] <= rx_sync;
    end

    // Output control
    always @(posedge clk or posedge rst) begin
        if (rst) begin
            rx_data       <= 8'b0;
            rx_done       <= 1'b0;
            framing_error <= 1'b0;
        end else begin
            rx_done       <= 1'b0;
            framing_error <= 1'b0;

            if ((state == STOP) &&
                (baud_counter == CLKS_PER_BIT-1)) begin
                if (rx_sync == 1'b1) begin
                    rx_data <= rx_shift_reg;
                    rx_done <= 1'b1;
                end else begin
                    framing_error <= 1'b1;
                end
            end
        end
    end

endmodule
