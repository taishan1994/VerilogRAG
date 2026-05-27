module uart_tx_16bit (
    input         clk,
    input         rst,
    input         tx_en,
    input  [15:0] din,
    output reg    tx
);

    // UART transmitter states
    parameter [1:0] ST_IDLE  = 2'b00;
    parameter [1:0] ST_START = 2'b01;
    parameter [1:0] ST_DATA  = 2'b10;
    parameter [1:0] ST_STOP  = 2'b11;

    reg [1:0]  state;
    reg [15:0] shift_reg;
    reg [4:0]  bit_cnt;

    // UART transmit logic
    // Frame format: 1 start bit, 16 data bits (LSB first), 1 stop bit
    always @(posedge clk or posedge rst) begin
        if (rst) begin
            state     <= ST_IDLE;
            shift_reg <= 16'd0;
            bit_cnt   <= 5'd0;
            tx        <= 1'b1;   // UART idle line is high
        end else begin
            case (state)
                ST_IDLE: begin
                    tx <= 1'b1;
                    if (tx_en) begin
                        shift_reg <= din;
                        bit_cnt   <= 5'd0;
                        state     <= ST_START;
                    end
                end

                ST_START: begin
                    tx    <= 1'b0;      // Start bit
                    state <= ST_DATA;
                end

                ST_DATA: begin
                    tx <= shift_reg[0]; // Send LSB first
                    if (bit_cnt == 5'd15) begin
                        state <= ST_STOP;
                    end else begin
                        bit_cnt <= bit_cnt + 5'd1;
                    end
                    shift_reg <= {1'b0, shift_reg[15:1]};
                end

                ST_STOP: begin
                    tx    <= 1'b1;      // Stop bit
                    state <= ST_IDLE;
                end

                default: begin
                    state     <= ST_IDLE;
                    shift_reg <= 16'd0;
                    bit_cnt   <= 5'd0;
                    tx        <= 1'b1;
                end
            endcase
        end
    end

endmodule