module uart_tx_32bit (
    input              clk,
    input              rst,
    input              tx_en,
    input      [31:0]  din,
    output reg         tx
);

    // UART frame:
    //   1 start bit  : 0
    //   32 data bits : LSB first
    //   1 stop bit   : 1
    //
    // One bit is transmitted per clock cycle.
    // A new transmission starts when tx_en is asserted while the transmitter is idle.
    // tx_en is ignored while a transmission is already in progress.

    reg        busy;
    reg [31:0] shifter;
    reg [5:0]  bit_cnt;   // counts transmitted bits: 0=start, 1..32=data, 33=stop

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            tx      <= 1'b1;      // UART idle state
            busy    <= 1'b0;
            shifter <= 32'd0;
            bit_cnt <= 6'd0;
        end else begin
            if (!busy) begin
                tx <= 1'b1;       // hold idle high when not transmitting

                if (tx_en) begin
                    busy    <= 1'b1;
                    shifter <= din;
                    bit_cnt <= 6'd0;
                    tx      <= 1'b0;  // transmit start bit immediately
                end
            end else begin
                bit_cnt <= bit_cnt + 6'd1;

                if (bit_cnt < 6'd32) begin
                    // Transmit data bits, LSB first
                    tx      <= shifter[0];
                    shifter <= {1'b0, shifter[31:1]};
                end else if (bit_cnt == 6'd32) begin
                    // Transmit stop bit
                    tx <= 1'b1;
                end else begin
                    // Transmission complete, return to idle
                    tx      <= 1'b1;
                    busy    <= 1'b0;
                    bit_cnt <= 6'd0;
                end
            end
        end
    end

endmodule