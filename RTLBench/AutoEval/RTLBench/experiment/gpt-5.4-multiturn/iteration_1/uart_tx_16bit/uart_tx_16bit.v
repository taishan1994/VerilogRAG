module uart_tx_16bit (
    input             clk,
    input             rst,
    input             tx_en,
    input      [15:0] din,
    output reg        tx
);

    // UART frame format used here:
    //   1 start bit  : 0
    //   16 data bits : LSB first
    //   1 stop bit   : 1
    //
    // Since no baud-rate divider is specified, this transmitter outputs
    // one UART bit per clk cycle.
    //
    // Behavior:
    // - tx idles high.
    // - When tx_en is asserted while the transmitter is idle, din is latched
    //   and transmission starts immediately with the start bit.
    // - tx_en is ignored while a frame is already being transmitted.

    reg [17:0] shifter;   // {stop bit, data[15:0], start bit}
    reg [4:0]  bit_cnt;   // Counts transmitted bits after the start bit
    reg        busy;

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            tx      <= 1'b1;       // UART idle state
            shifter <= 18'h3FFFF;
            bit_cnt <= 5'd0;
            busy    <= 1'b0;
        end else begin
            if (!busy) begin
                tx <= 1'b1;        // Idle high when not transmitting

                // Start a new transmission whenever tx_en is asserted in idle.
                if (tx_en) begin
                    shifter <= {1'b1, din, 1'b0};
                    bit_cnt <= 5'd0;
                    busy    <= 1'b1;
                    tx      <= 1'b0;   // Start bit immediately
                end
            end else begin
                // While busy, present the next bit each clock.
                // shifter[1] is the next bit after the current tx bit.
                tx      <= shifter[1];
                shifter <= {1'b1, shifter[17:1]};

                // bit_cnt meanings during busy state:
                //   0  -> output data bit 0
                //   1  -> output data bit 1
                //   ...
                //   15 -> output data bit 15
                //   16 -> output stop bit and then finish
                if (bit_cnt == 5'd16) begin
                    busy    <= 1'b0;
                    bit_cnt <= 5'd0;
                end else begin
                    bit_cnt <= bit_cnt + 5'd1;
                end
            end
        end
    end

endmodule