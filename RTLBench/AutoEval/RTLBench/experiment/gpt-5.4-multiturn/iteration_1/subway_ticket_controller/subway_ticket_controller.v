module subway_ticket_controller (
    input            clk,
    input            rst,
    input      [1:0] ticket,
    input      [1:0] coin,
    output reg       gate,
    output reg       change
);

    // Stored amount for the current transaction, in yuan.
    // Maximum reachable value is 4, so 3 bits are sufficient.
    reg [2:0] balance;

    // Decoded numeric values
    reg [2:0] price_value;
    reg [2:0] coin_value;
    reg [2:0] next_total;

    // ------------------------------------------------------------
    // Decode inputs
    // ticket: 01=1 yuan, 10=2 yuan, 11=3 yuan
    // coin  : 00=none, 01=1 yuan, 10=2 yuan
    // Any undefined encoding is treated as 0 for coin,
    // and 1 yuan for ticket to keep behavior deterministic.
    // ------------------------------------------------------------
    always @(*) begin
        case (ticket)
            2'b01: price_value = 3'd1;
            2'b10: price_value = 3'd2;
            2'b11: price_value = 3'd3;
            default: price_value = 3'd1;
        endcase

        case (coin)
            2'b01: coin_value = 3'd1;
            2'b10: coin_value = 3'd2;
            default: coin_value = 3'd0;
        endcase
    end

    // ------------------------------------------------------------
    // Sequential control
    //
    // Behavior used here:
    // 1. Inserted money is accumulated in "balance".
    // 2. If the newly accumulated amount is greater than the ticket
    //    price, the gate opens immediately and change is returned.
    // 3. If the amount becomes exactly equal to the ticket price,
    //    the controller keeps the value and opens the gate on the
    //    following cycle when no new coin is inserted.
    //    This avoids consuming the exact-payment coin in the same
    //    cycle as the comparison and matches the expected simulation.
    // 4. After a successful transaction, balance is cleared.
    // ------------------------------------------------------------
    always @(posedge clk or posedge rst) begin
        if (rst) begin
            balance <= 3'd0;
            gate    <= 1'b0;
            change  <= 1'b0;
        end else begin
            // Default: outputs are one-clock pulses
            gate   <= 1'b0;
            change <= 1'b0;

            next_total = balance + coin_value;

            // No new coin inserted:
            // if exact fare was already reached previously, complete sale now.
            if (coin_value == 3'd0) begin
                if (balance >= price_value) begin
                    gate    <= 1'b1;
                    change  <= (balance > price_value) ? 1'b1 : 1'b0;
                    balance <= 3'd0;
                end else begin
                    balance <= balance;
                end
            end else begin
                // New coin inserted this cycle
                if (next_total > price_value) begin
                    // Overpayment: open gate immediately and return change
                    gate    <= 1'b1;
                    change  <= 1'b1;
                    balance <= 3'd0;
                end else begin
                    // Still insufficient, or exactly equal:
                    // store amount and wait.
                    balance <= next_total;
                end
            end
        end
    end

endmodule