module subway_ticket_controller (
    input        clk,
    input        rst,
    input  [1:0] ticket,   // Ticket price: 1~3 yuan
    input  [1:0] coin,     // 00=none, 01=1 yuan, 10=2 yuan
    output reg   gate,     // Gate open pulse
    output reg   change    // Change pulse
);

    // Stores current accumulated amount before ticket is issued
    // Valid stored values are 0, 1, or 2 yuan.
    reg [1:0] balance;
    reg [1:0] next_balance;

    reg       next_gate;
    reg       next_change;

    reg [1:0] coin_value;
    reg [2:0] total_value;

    // Combinational next-state / next-output logic
    always @(*) begin
        // Default assignments
        coin_value    = 2'd0;
        total_value   = 3'd0;
        next_balance  = balance;
        next_gate     = 1'b0;
        next_change   = 1'b0;

        // Decode coin input
        case (coin)
            2'b01: coin_value = 2'd1; // 1 yuan
            2'b10: coin_value = 2'd2; // 2 yuan
            default: coin_value = 2'd0; // no coin / invalid
        endcase

        // Current total after this cycle's coin insertion
        total_value = balance + coin_value;

        // If a coin is inserted, check whether the ticket price is met
        if (coin_value != 2'd0) begin
            if (total_value >= {1'b0, ticket}) begin
                next_gate    = 1'b1;                       // Open gate
                next_change  = (total_value > {1'b0, ticket}); // Return change if overpaid
                next_balance = 2'd0;                       // Reset balance after issuing ticket
            end
            else begin
                // Keep accumulating money
                // Since maximum useful unpaid balance is 2 yuan, store up to 2
                if (total_value >= 3'd2)
                    next_balance = 2'd2;
                else
                    next_balance = total_value[1:0];
            end
        end
    end

    // Sequential state/output registers
    always @(posedge clk or posedge rst) begin
        if (rst) begin
            balance <= 2'd0;
            gate    <= 1'b0;
            change  <= 1'b0;
        end
        else begin
            balance <= next_balance;
            gate    <= next_gate;
            change  <= next_change;
        end
    end

endmodule