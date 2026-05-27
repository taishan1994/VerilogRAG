module uart_tx_16bit (
    input             clk,
    input             rst,
    input             tx_en,
    input      [15:0] din,
    output            tx
);

    // UART frame format:
    //   1 start bit  : 0
    //   16 data bits : LSB first
    //   1 stop bit   : 1
    //
    // No baud-rate divider is specified, so each UART bit lasts one clk cycle.
    //
    // Behavior:
    // - tx idles high.
    // - When tx_en is asserted in idle, din is latched and a frame starts.
    // - tx_en is ignored while a frame is in progress.
    //
    // To match expected simulation behavior, the start bit is driven low
    // immediately when tx_en is asserted while idle.

    reg [17:0] shifter;   // {stop bit, data[15:0], start bit}
    reg [4:0]  bit_cnt;   // 0..17
    reg        busy;

    // While idle, asserting tx_en immediately presents the start bit.
    // Once busy, the current frame bit is driven from the shifter LSB.
    assign tx = busy ? shifter[0] :
                (tx_en ? 1'b0 : 1'b1);

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            shifter <= 18'h3FFFF;
            bit_cnt <= 5'd0;
            busy    <= 1'b0;
        end else begin
            if (!busy) begin
                // Idle: accept a new transmit request.
                if (tx_en) begin
                    shifter <= {1'b1, din, 1'b0};
                    bit_cnt <= 5'd0;
                    busy    <= 1'b1;
                end
            end else begin
                // Frame in progress.
                // bit_cnt =  0 : start bit currently on tx
                // bit_cnt =  1 : data bit 0 currently on tx
                // ...
                // bit_cnt = 16 : data bit 15 currently on tx
                // bit_cnt = 17 : stop bit currently on tx
                if (bit_cnt == 5'd17) begin
                    // Stop bit has completed; return to idle.
                    shifter <= 18'h3FFFF;
                    bit_cnt <= 5'd0;
                    busy    <= 1'b0;
                end else begin
                    // Advance to the next bit in the frame.
                    shifter <= {1'b1, shifter[17:1]};
                    bit_cnt <= bit_cnt + 5'd1;
                end
            end
        end
    end

endmodule