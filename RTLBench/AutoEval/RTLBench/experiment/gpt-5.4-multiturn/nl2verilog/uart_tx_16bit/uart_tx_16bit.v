module uart_tx_16bit (
    input              clk,
    input              rst,
    input              tx_en,
    input      [15:0]  din,
    output reg         tx
);

    // UART frame:
    // 1 start bit  (0)
    // 16 data bits (LSB first)
    // 1 stop bit   (1)
    //
    // Note:
    // This implementation shifts one UART bit per clk cycle because
    // no baud-rate control input is provided in the specification.

    reg [15:0] shift_reg;
    reg [4:0]  bit_cnt;
    reg        busy;
    reg        tx_en_d;

    wire tx_en_rise;

    assign tx_en_rise = tx_en & ~tx_en_d;

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            tx       <= 1'b1;   // UART idle state
            shift_reg <= 16'h0000;
            bit_cnt   <= 5'd0;
            busy      <= 1'b0;
            tx_en_d   <= 1'b0;
        end else begin
            // Register tx_en for rising-edge detection
            tx_en_d <= tx_en;

            if (!busy) begin
                tx <= 1'b1; // Idle high

                // Start transmission on tx_en rising edge
                if (tx_en_rise) begin
                    busy      <= 1'b1;
                    shift_reg <= din;
                    bit_cnt   <= 5'd0;
                    tx        <= 1'b0; // Start bit
                end
            end else begin
                bit_cnt <= bit_cnt + 5'd1;

                case (bit_cnt)
                    // Data bits 0 to 15, LSB first
                    5'd0:  tx <= shift_reg[0];
                    5'd1:  tx <= shift_reg[1];
                    5'd2:  tx <= shift_reg[2];
                    5'd3:  tx <= shift_reg[3];
                    5'd4:  tx <= shift_reg[4];
                    5'd5:  tx <= shift_reg[5];
                    5'd6:  tx <= shift_reg[6];
                    5'd7:  tx <= shift_reg[7];
                    5'd8:  tx <= shift_reg[8];
                    5'd9:  tx <= shift_reg[9];
                    5'd10: tx <= shift_reg[10];
                    5'd11: tx <= shift_reg[11];
                    5'd12: tx <= shift_reg[12];
                    5'd13: tx <= shift_reg[13];
                    5'd14: tx <= shift_reg[14];
                    5'd15: tx <= shift_reg[15];

                    // Stop bit
                    5'd16: tx <= 1'b1;

                    default: begin
                        tx   <= 1'b1;
                        busy <= 1'b0;
                    end
                endcase
            end
        end
    end

endmodule