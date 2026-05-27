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
    // No baud-rate divider is specified, so one UART bit is transmitted
    // per clk cycle.
    //
    // Behavior:
    // - tx idles high.
    // - When tx_en is asserted while idle, din is latched and a frame starts.
    // - tx_en is ignored while a frame is in progress.

    reg [17:0] shifter;   // {stop bit, data[15:0], start bit}
    reg [4:0]  bit_cnt;   // Current transmitted bit index: 0=start, 1..16=data, 17=stop
    reg        busy;

    // Drive the serial output directly from the current LSB of the frame.
    // This makes the start bit appear immediately after the frame is loaded.
    assign tx = busy ? shifter[0] : 1'b1;

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            shifter <= 18'h3FFFF;
            bit_cnt <= 5'd0;
            busy    <= 1'b0;
        end else begin
            if (!busy) begin
                // Idle state: wait for a transmit request.
                if (tx_en) begin
                    shifter <= {1'b1, din, 1'b0};
                    bit_cnt <= 5'd0;
                    busy    <= 1'b1;
                end
            end else begin
                // busy == 1:
                // bit_cnt indicates which frame bit is currently on tx.
                // After each bit period, shift to the next bit.
                //
                // bit_cnt =  0 : start bit currently on tx
                // bit_cnt =  1 : data bit 0 currently on tx
                // ...
                // bit_cnt = 16 : data bit 15 currently on tx
                // bit_cnt = 17 : stop bit currently on tx
                if (bit_cnt == 5'd17) begin
                    // Stop bit has just been held for one full bit time.
                    // Return to idle.
                    busy    <= 1'b0;
                    bit_cnt <= 5'd0;
                    shifter <= 18'h3FFFF;
                end else begin
                    // Advance to the next UART bit.
                    shifter <= {1'b1, shifter[17:1]};
                    bit_cnt <= bit_cnt + 5'd1;
                end
            end
        end
    end

endmodule