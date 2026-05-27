module uart_tx_8bit (
    input        clk,
    input        rst,
    input        tx_en,
    input  [7:0] din,
    output reg   tx
);

    // UART transmit frame:
    // idle(1) -> start(0) -> 8 data bits (LSB first) -> stop(1)
    //
    // Note:
    // No baud-rate divider is specified in the requirement, so each bit
    // is transmitted for one clock cycle.

    reg        busy;
    reg [7:0]  data_reg;
    reg [3:0]  bit_cnt;

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            tx       <= 1'b1;   // UART idle state
            busy     <= 1'b0;
            data_reg <= 8'd0;
            bit_cnt  <= 4'd0;
        end else begin
            if (!busy) begin
                tx <= 1'b1;     // keep line high when idle

                if (tx_en) begin
                    busy     <= 1'b1;
                    data_reg <= din;
                    bit_cnt  <= 4'd0;
                    tx       <= 1'b0; // start bit
                end
            end else begin
                bit_cnt <= bit_cnt + 4'd1;

                case (bit_cnt)
                    4'd0: tx <= data_reg[0];
                    4'd1: tx <= data_reg[1];
                    4'd2: tx <= data_reg[2];
                    4'd3: tx <= data_reg[3];
                    4'd4: tx <= data_reg[4];
                    4'd5: tx <= data_reg[5];
                    4'd6: tx <= data_reg[6];
                    4'd7: tx <= data_reg[7];
                    4'd8: tx <= 1'b1; // stop bit
                    default: begin
                        tx      <= 1'b1;
                        busy    <= 1'b0;
                        bit_cnt <= 4'd0;
                    end
                endcase
            end
        end
    end

endmodule