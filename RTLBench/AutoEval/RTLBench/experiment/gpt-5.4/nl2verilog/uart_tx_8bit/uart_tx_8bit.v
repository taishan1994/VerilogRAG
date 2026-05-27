module uart_tx_8bit (
    input        clk,     // System clock
    input        rst,     // Active-high synchronous reset
    input        tx_en,   // Transmit enable, sampled in IDLE state
    input  [7:0] din,     // Parallel data to transmit
    output reg   tx       // UART transmit line
);

    // UART transmitter states
    parameter [1:0] IDLE  = 2'b00,
                    START = 2'b01,
                    DATA  = 2'b10,
                    STOP  = 2'b11;

    reg [1:0] state;
    reg [7:0] shift_reg;
    reg [2:0] bit_cnt;

    // Transmitter state machine
    // Format: 1 start bit (0), 8 data bits (LSB first), 1 stop bit (1)
    always @(posedge clk) begin
        if (rst) begin
            state     <= IDLE;
            shift_reg <= 8'b00000000;
            bit_cnt   <= 3'b000;
            tx        <= 1'b1; // UART line is idle high
        end else begin
            case (state)
                IDLE: begin
                    tx <= 1'b1; // Idle line level
                    bit_cnt <= 3'b000;

                    if (tx_en) begin
                        shift_reg <= din;
                        state     <= START;
                    end
                end

                START: begin
                    tx    <= 1'b0; // Start bit
                    state <= DATA;
                end

                DATA: begin
                    tx <= shift_reg[0];                     // Transmit LSB first
                    shift_reg <= {1'b0, shift_reg[7:1]};   // Shift right for next bit

                    if (bit_cnt == 3'd7) begin
                        bit_cnt <= 3'b000;
                        state   <= STOP;
                    end else begin
                        bit_cnt <= bit_cnt + 3'd1;
                        state   <= DATA;
                    end
                end

                STOP: begin
                    tx    <= 1'b1; // Stop bit
                    state <= IDLE;
                end

                default: begin
                    state     <= IDLE;
                    shift_reg <= 8'b00000000;
                    bit_cnt   <= 3'b000;
                    tx        <= 1'b1;
                end
            endcase
        end
    end

endmodule