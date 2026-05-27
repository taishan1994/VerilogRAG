module uart_tx_8bit (
    input         clk,
    input         rst,
    input         tx_en,
    input  [7:0]  din,
    output reg    tx
);

    // Simple UART transmitter:
    // - 1 start bit  (0)
    // - 8 data bits  (LSB first)
    // - 1 stop bit   (1)
    // Note: No baud-rate divider is specified in the requirement,
    // so each bit is transmitted for one clk cycle.

    localparam [1:0]
        ST_IDLE  = 2'b00,
        ST_START = 2'b01,
        ST_DATA  = 2'b10,
        ST_STOP  = 2'b11;

    reg [1:0] state;
    reg [7:0] shifter;
    reg [2:0] bit_cnt;

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            state   <= ST_IDLE;
            shifter <= 8'b0;
            bit_cnt <= 3'b0;
            tx      <= 1'b1; // UART idle line is high
        end else begin
            case (state)
                ST_IDLE: begin
                    tx <= 1'b1;
                    if (tx_en) begin
                        shifter <= din;
                        bit_cnt <= 3'b0;
                        tx      <= 1'b0;     // start bit
                        state   <= ST_START;
                    end
                end

                ST_START: begin
                    tx      <= shifter[0];               // send bit 0
                    shifter <= {1'b0, shifter[7:1]};    // shift right
                    bit_cnt <= 3'd1;
                    state   <= ST_DATA;
                end

                ST_DATA: begin
                    tx      <= shifter[0];
                    shifter <= {1'b0, shifter[7:1]};

                    if (bit_cnt == 3'd7) begin
                        state <= ST_STOP;
                    end else begin
                        bit_cnt <= bit_cnt + 3'd1;
                    end
                end

                ST_STOP: begin
                    tx    <= 1'b1; // stop bit
                    state <= ST_IDLE;
                end

                default: begin
                    state   <= ST_IDLE;
                    shifter <= 8'b0;
                    bit_cnt <= 3'b0;
                    tx      <= 1'b1;
                end
            endcase
        end
    end

endmodule