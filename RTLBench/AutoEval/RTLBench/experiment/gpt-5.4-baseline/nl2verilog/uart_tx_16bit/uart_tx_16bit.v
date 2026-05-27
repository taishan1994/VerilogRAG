module uart_tx_16bit (
    input              clk,
    input              rst,
    input              tx_en,
    input      [15:0]  din,
    output reg         tx
);

    // UART frame:
    // 1 start bit  = 0
    // 16 data bits = din[15:0], LSB first
    // 1 stop bit   = 1
    //
    // This implementation transmits one bit per clock cycle.
    // A new transmission starts when tx_en is asserted while the transmitter is idle.

    reg [17:0] shift_reg;
    reg [4:0]  bit_cnt;
    reg        busy;

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            shift_reg <= 18'h3FFFF;
            bit_cnt   <= 5'd0;
            busy      <= 1'b0;
            tx        <= 1'b1;   // Idle line state
        end else begin
            if (!busy) begin
                tx <= 1'b1;      // Keep line idle high when not transmitting

                if (tx_en) begin
                    // Load frame into shift register:
                    // {stop_bit, data[15:0], start_bit}
                    shift_reg <= {1'b1, din, 1'b0};
                    bit_cnt   <= 5'd18;
                    busy      <= 1'b1;
                    tx        <= 1'b0; // Transmit start bit immediately
                end
            end else begin
                // Shift out one bit per clock, LSB first
                shift_reg <= {1'b1, shift_reg[17:1]};
                tx        <= shift_reg[1];
                bit_cnt   <= bit_cnt - 5'd1;

                if (bit_cnt == 5'd1) begin
                    busy <= 1'b0;
                end
            end
        end
    end

endmodule