module vend_controller(
    input        clk,
    input        rst,
    input  [1:0] coin,       // 00 = no coin, 01 = 1 yuan, 10 = 2 yuan
    input  [1:0] item_sel,   // 01 = item priced at 3 yuan, 10 = item priced at 5 yuan
    output reg   dispense,
    output reg [1:0] change
);

    // Internal credit register.
    // Range limited to 0~6 yuan:
    // - maximum item price is 5 yuan
    // - maximum single inserted coin is 2 yuan
    // So 6 yuan is enough to cover the largest useful credit for one transaction.
    reg [2:0] credit;

    // Combinational decoded values
    reg [1:0] coin_value;
    reg [2:0] item_price;
    reg       valid_item;
    reg [2:0] credit_after_coin;

    // Decode coin input
    always @(*) begin
        case (coin)
            2'b01: coin_value = 2'd1;
            2'b10: coin_value = 2'd2;
            default: coin_value = 2'd0;
        endcase
    end

    // Decode item selection
    always @(*) begin
        valid_item = 1'b1;
        case (item_sel)
            2'b01: item_price = 3'd3; // Item 0: 3 yuan
            2'b10: item_price = 3'd5; // Item 1: 5 yuan
            default: begin
                item_price = 3'd0;
                valid_item = 1'b0;
            end
        endcase
    end

    // Compute credit after current coin insertion, with saturation at 6
    always @(*) begin
        credit_after_coin = credit + coin_value;
        if (credit_after_coin > 3'd6)
            credit_after_coin = 3'd6;
    end

    // Main sequential logic
    always @(posedge clk or posedge rst) begin
        if (rst) begin
            credit    <= 3'd0;
            dispense  <= 1'b0;
            change    <= 2'd0;
        end else begin
            // Default outputs are deasserted each cycle unless a vend occurs
            dispense <= 1'b0;
            change   <= 2'd0;

            if (valid_item && (credit_after_coin >= item_price)) begin
                // Enough money inserted: dispense item and return change
                dispense <= 1'b1;
                change   <= credit_after_coin - item_price;
                credit   <= 3'd0;
            end else begin
                // Not enough money yet, or no valid item selected
                credit <= credit_after_coin;
            end
        end
    end

endmodule