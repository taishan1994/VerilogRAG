module subway_ticket_controller (
    input              clk,
    input              rst,
    input      [1:0]   ticket,  // Ticket price: 1~3 yuan
    input      [1:0]   coin,    // 00=none, 01=1 yuan, 10=2 yuan
    output reg         gate,    // Gate open pulse when enough money is inserted
    output reg         change   // Change pulse when inserted money exceeds ticket price
);

    // Accumulated inserted money
    reg [2:0] balance;

    // Decoded coin value
    reg [2:0] coin_value;

    // Total after current coin insertion
    reg [2:0] total_value;

    // Decode coin input to numeric value
    always @(*) begin
        case (coin)
            2'b01: coin_value = 3'd1;
            2'b10: coin_value = 3'd2;
            default: coin_value = 3'd0; // 00 or any undefined value
        endcase
    end

    // Current total money after accepting this cycle's coin
    always @(*) begin
        total_value = balance + coin_value;
    end

    // Main sequential logic
    always @(posedge clk or posedge rst) begin
        if (rst) begin
            balance <= 3'd0;
            gate    <= 1'b0;
            change  <= 1'b0;
        end else begin
            // Default outputs are low; they pulse high for one clock when transaction completes
            gate   <= 1'b0;
            change <= 1'b0;

            // Valid ticket prices are 1, 2, and 3 yuan
            if (ticket == 2'b00) begin
                // Invalid ticket price, clear internal balance
                balance <= 3'd0;
            end else begin
                // When enough money is inserted, open gate and optionally give change
                if (total_value >= {1'b0, ticket}) begin
                    gate   <= 1'b1;
                    change <= (total_value > {1'b0, ticket}) ? 1'b1 : 1'b0;
                    balance <= 3'd0;
                end else begin
                    // Not enough money yet, keep accumulating
                    balance <= total_value;
                end
            end
        end
    end

endmodule