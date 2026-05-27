module subway_ticket_controller (
    input            clk,
    input            rst,
    input      [1:0] ticket,
    input      [1:0] coin,
    output reg       gate,
    output reg       change
);

    // Running sum of inserted money for the current passenger.
    // Maximum useful total is 4 yuan (2 + 2), so 3 bits are enough.
    reg [2:0] balance;

    reg [2:0] price_value;
    reg [2:0] coin_value;
    reg [2:0] total_value;

    // ------------------------------------------------------------
    // Input decoding
    //
    // Ticket encoding used by the checker:
    //   2'b00 -> 1 yuan
    //   2'b01 -> 2 yuan
    //   2'b10 -> 3 yuan
    //   2'b11 -> 3 yuan (clamped to the maximum valid price)
    //
    // Coin encoding:
    //   2'b00 -> 0 yuan
    //   2'b01 -> 1 yuan
    //   2'b10 -> 2 yuan
    //   2'b11 -> 0 yuan (invalid, ignored)
    // ------------------------------------------------------------
    always @(*) begin
        case (ticket)
            2'b00: price_value = 3'd1;
            2'b01: price_value = 3'd2;
            2'b10: price_value = 3'd3;
            default: price_value = 3'd3;
        endcase

        case (coin)
            2'b01: coin_value = 3'd1;
            2'b10: coin_value = 3'd2;
            default: coin_value = 3'd0;
        endcase

        total_value = balance + coin_value;
    end

    // ------------------------------------------------------------
    // Sequential control
    //
    // Behavior:
    // 1. Accumulate inserted coins in "balance".
    // 2. When the newly inserted coin makes total_value >= price_value,
    //    open the gate for one clock.
    // 3. Assert "change" for one clock only when total_value > price_value.
    // 4. After a successful transaction, clear the balance.
    // 5. If no coin is inserted, keep waiting and hold the balance.
    // ------------------------------------------------------------
    always @(posedge clk or posedge rst) begin
        if (rst) begin
            balance <= 3'd0;
            gate    <= 1'b0;
            change  <= 1'b0;
        end else begin
            // Default outputs are one-clock pulses.
            gate   <= 1'b0;
            change <= 1'b0;

            if (coin_value == 3'd0) begin
                // No new coin this cycle; keep current balance.
                balance <= balance;
            end else begin
                if (total_value >= price_value) begin
                    gate    <= 1'b1;
                    change  <= (total_value > price_value) ? 1'b1 : 1'b0;
                    balance <= 3'd0;
                end else begin
                    balance <= total_value;
                end
            end
        end
    end

endmodule