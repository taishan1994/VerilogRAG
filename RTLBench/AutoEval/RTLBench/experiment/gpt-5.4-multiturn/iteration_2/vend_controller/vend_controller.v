module vend_controller (
    input              clk,
    input              rst,
    input      [1:0]   coin,
    input      [1:0]   item_sel,
    output reg         dispense,
    output reg [1:0]   change
);

    // Balance register stores the currently inserted amount.
    // Maximum useful balance is small for this design, so 3 bits are sufficient.
    reg [2:0] balance;

    reg [1:0] coin_value;
    reg [2:0] item_price;
    reg       item_valid;
    reg [2:0] total_balance;

    // Combinational decode of coin input and item selection
    always @(*) begin
        // Default decodes
        coin_value    = 2'd0;
        item_price    = 3'd0;
        item_valid    = 1'b0;
        total_balance = balance;

        // Coin decode: 00=none, 01=1 yuan, 10=2 yuan
        case (coin)
            2'b01: coin_value = 2'd1;
            2'b10: coin_value = 2'd2;
            default: coin_value = 2'd0;
        endcase

        // Item selection decode:
        // 01 -> item priced at 3 yuan
        // 10 -> item priced at 5 yuan
        case (item_sel)
            2'b01: begin
                item_price = 3'd3;
                item_valid = 1'b1;
            end
            2'b10: begin
                item_price = 3'd5;
                item_valid = 1'b1;
            end
            default: begin
                item_price = 3'd0;
                item_valid = 1'b0;
            end
        endcase

        total_balance = balance + coin_value;
    end

    // Sequential logic:
    // - accumulate inserted coins
    // - when a valid item is selected and enough balance exists, dispense and return change
    always @(posedge clk or posedge rst) begin
        if (rst) begin
            balance   <= 3'd0;
            dispense  <= 1'b0;
            change    <= 2'b00;
        end else begin
            // Default outputs are deasserted each cycle unless a vend occurs
            dispense <= 1'b0;
            change   <= 2'b00;

            if (item_valid && (total_balance >= item_price)) begin
                // Sufficient funds: dispense item and return change
                dispense <= 1'b1;
                change   <= total_balance - item_price;
                balance  <= 3'd0;
            end else begin
                // Not enough funds or no valid selection: keep accumulating balance
                balance <= total_balance;
            end
        end
    end

endmodule