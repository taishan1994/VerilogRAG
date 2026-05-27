module vend_controller (
    input              clk,
    input              rst,
    input      [1:0]   coin,
    input      [1:0]   item_sel,
    output reg         dispense,
    output reg [1:0]   change
);

    // Internal balance register
    reg [2:0] balance;

    // Internal combinational values
    reg [2:0] coin_value;
    reg [2:0] price;
    reg       valid_item;
    reg [2:0] next_balance;

    // Decode coin input:
    // 00 = no coin
    // 01 = 1 yuan
    // 10 = 2 yuan
    // 11 = invalid, treated as no coin
    always @(*) begin
        case (coin)
            2'b01: coin_value = 3'd1;
            2'b10: coin_value = 3'd2;
            default: coin_value = 3'd0;
        endcase
    end

    // Decode selected item price:
    // 01 = item priced at 3 yuan
    // 10 = item priced at 5 yuan
    // other values = no valid selection
    always @(*) begin
        case (item_sel)
            2'b01: begin
                price      = 3'd3;
                valid_item = 1'b1;
            end
            2'b10: begin
                price      = 3'd5;
                valid_item = 1'b1;
            end
            default: begin
                price      = 3'd0;
                valid_item = 1'b0;
            end
        endcase
    end

    // Sequential vending machine control
    always @(posedge clk or posedge rst) begin
        if (rst) begin
            balance  <= 3'd0;
            dispense <= 1'b0;
            change   <= 2'b00;
        end else begin
            // Default outputs are deasserted each clock unless a vend occurs
            dispense <= 1'b0;
            change   <= 2'b00;

            // Add current coin to stored balance
            next_balance = balance + coin_value;

            // If a valid item is selected and enough money is available, vend item
            if (valid_item && (next_balance >= price)) begin
                dispense <= 1'b1;
                change   <= next_balance - price;
                balance  <= 3'd0;
            end else begin
                // Otherwise, keep accumulating balance
                balance <= next_balance;
            end
        end
    end

endmodule