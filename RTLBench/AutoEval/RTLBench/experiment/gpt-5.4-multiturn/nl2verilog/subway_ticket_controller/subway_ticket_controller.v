module subway_ticket_controller (
    input             clk,
    input             rst,
    input      [1:0]  ticket,
    input      [1:0]  coin,
    output reg        gate,
    output reg        change
);

    // Accumulated inserted money, in yuan.
    // Maximum useful value is 4 (ticket max 3, coin max 2), so 3 bits are enough.
    reg [2:0] balance;

    reg [2:0] price_value;
    reg [2:0] coin_value;
    reg [2:0] total_value;

    // Decode ticket price and coin input to numeric values
    always @(*) begin
        // Ticket price is defined as 1~3 yuan.
        // If an invalid 0 is applied, treat it as 1 yuan.
        case (ticket)
            2'b01: price_value = 3'd1;
            2'b10: price_value = 3'd2;
            2'b11: price_value = 3'd3;
            default: price_value = 3'd1;
        endcase

        // Coin input: 00=none, 01=1 yuan, 10=2 yuan
        case (coin)
            2'b01: coin_value = 3'd1;
            2'b10: coin_value = 3'd2;
            default: coin_value = 3'd0;
        endcase
    end

    // Sequential control:
    // - accumulate inserted money
    // - open gate when enough money is inserted
    // - assert change when inserted money exceeds ticket price
    // - clear balance after a successful transaction
    always @(posedge clk or posedge rst) begin
        if (rst) begin
            balance <= 3'd0;
            gate    <= 1'b0;
            change  <= 1'b0;
        end else begin
            // Default outputs are deasserted; they pulse for one clock on success
            gate   <= 1'b0;
            change <= 1'b0;

            total_value = balance + coin_value;

            if (total_value >= price_value) begin
                gate   <= 1'b1;
                change <= (total_value > price_value) ? 1'b1 : 1'b0;
                balance <= 3'd0;
            end else begin
                balance <= total_value;
            end
        end
    end

endmodule