module uart_tx_16bit (
    input        clk,
    input        rst,
    input        tx_en,
    input  [15:0] din,
    output reg   tx
);

    // UART transmitter state encoding
    localparam [1:0] IDLE  = 2'b00,
                     START = 2'b01,
                     DATA  = 2'b10,
                     STOP  = 2'b11;

    reg [1:0]  state;
    reg [15:0] shift_reg;
    reg [3:0]  bit_cnt;

    // Transmit logic
    // One bit is sent per clock cycle:
    // START bit (0) -> 16 data bits LSB first -> STOP bit (1)
    always @(posedge clk or posedge rst) begin
        if (rst) begin
            state     <= IDLE;
            shift_reg <= 16'd0;
            bit_cnt   <= 4'd0;
            tx        <= 1'b1; // UART line idle state
        end else begin
            case (state)
                IDLE: begin
                    tx <= 1'b1; // idle high
                    if (tx_en) begin
                        shift_reg <= din;
                        bit_cnt   <= 4'd0;
                        state     <= START;
                    end
                end

                START: begin
                    tx    <= 1'b0; // start bit
                    state <= DATA;
                end

                DATA: begin
                    tx <= shift_reg[bit_cnt];
                    if (bit_cnt == 4'd15) begin
                        state <= STOP;
                    end else begin
                        bit_cnt <= bit_cnt + 4'd1;
                    end
                end

                STOP: begin
                    tx    <= 1'b1; // stop bit
                    state <= IDLE;
                end

                default: begin
                    state     <= IDLE;
                    shift_reg <= 16'd0;
                    bit_cnt   <= 4'd0;
                    tx        <= 1'b1;
                end
            endcase
        end
    end

endmodule