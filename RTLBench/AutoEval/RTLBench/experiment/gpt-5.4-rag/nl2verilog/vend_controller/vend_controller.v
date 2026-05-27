module vend_controller (
    input        clk,
    input        rst,
    input  [1:0] coin,      // 00 = no coin, 01 = 1 yuan, 10 = 2 yuan
    input  [1:0] item_sel,  // 01 = item priced at 3 yuan, 10 = item priced at 5 yuan
    output reg   dispense,
    output reg [1:0] change
);

    reg [2:0] balance;      // Stores inserted amount
    reg [1:0] coin_value;
    reg [2:0] item_price;
    reg       valid_item;
    reg [2:0] total_amount;

    // Decode coin input
    always @(*) begin
        case (coin)
            2'b01: coin_value = 2'd1;
            2'b10: coin_value = 2'd2;
            default: coin_value = 2'd0;
        endcase
    end

    // Decode selected item price
    always @(*) begin
        valid_item = 1'b1;
        case (item_sel)
            2'b01: item_price = 3'd3;
            2'b10: item_price = 3'd5;
            default: begin
                item_price = 3'd0;
                valid_item = 1'b0;
            end
        endcase
    end

    // Total amount after current coin insertion
    always @(*) begin
        total_amount = balance + coin_value;
    end

    // Main vending logic
    always @(posedge clk or posedge rst) begin
        if (rst) begin
            balance  <= 3'd0;
            dispense <= 1'b0;
            change   <= 2'd0;
        end else begin
            // Default outputs for each cycle
            dispense <= 1'b0;
            change   <= 2'd0;

            if (valid_item) begin
                if (total_amount >= item_price) begin
                    // Sufficient money inserted: dispense item and return change
                    dispense <= 1'b1;
                    change   <= total_amount - item_price;
                    balance  <= 3'd0;
                end else begin
                    // Not enough money yet: accumulate balance
                    balance <= total_amount;
                end
            end else begin
                // Invalid item selection: keep accumulating coins, no dispense
                balance <= total_amount;
            end
        end
    end

endmodule