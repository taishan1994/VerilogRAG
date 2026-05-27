module uart_tx_32bit (
    input         clk,
    input         rst,
    input         tx_en,
    input  [31:0] din,
    output reg    tx
);

    // UART transmitter states
    localparam [1:0]
        IDLE  = 2'b00,
        START = 2'b01,
        DATA  = 2'b10,
        STOP  = 2'b11;

    reg [1:0]  state;
    reg [31:0] shift_reg;
    reg [5:0]  bit_cnt;

    // Transmit logic
    // - Idle line is high
    // - One start bit (0)
    // - 32 data bits, LSB first
    // - One stop bit (1)
    always @(posedge clk or posedge rst) begin
        if (rst) begin
            state     <= IDLE;
            shift_reg <= 32'd0;
            bit_cnt   <= 6'd0;
            tx        <= 1'b1;
        end else begin
            case (state)
                IDLE: begin
                    tx <= 1'b1;
                    if (tx_en) begin
                        shift_reg <= din;
                        bit_cnt   <= 6'd0;
                        state     <= START;
                    end
                end

                START: begin
                    tx    <= 1'b0;
                    state <= DATA;
                end

                DATA: begin
                    tx <= shift_reg[0];
                    if (bit_cnt == 6'd31) begin
                        state <= STOP;
                    end else begin
                        bit_cnt <= bit_cnt + 6'd1;
                    end
                    shift_reg <= {1'b0, shift_reg[31:1]};
                end

                STOP: begin
                    tx    <= 1'b1;
                    state <= IDLE;
                end

                default: begin
                    state     <= IDLE;
                    shift_reg <= 32'd0;
                    bit_cnt   <= 6'd0;
                    tx        <= 1'b1;
                end
            endcase
        end
    end

endmodule