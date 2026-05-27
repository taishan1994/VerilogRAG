module subway_ticket_controller (
    input        clk,
    input        rst,
    input  [1:0] ticket,  // Ticket price: 1 to 3 yuan
    input  [1:0] coin,    // 00=none, 01=1 yuan, 10=2 yuan
    output reg   gate,    // Gate opens when enough money is inserted
    output reg   change   // Change is returned when inserted money exceeds price
);

    // Balance states:
    // 0 yuan, 1 yuan, 2 yuan accumulated
    localparam [1:0] BAL_0 = 2'd0;
    localparam [1:0] BAL_1 = 2'd1;
    localparam [1:0] BAL_2 = 2'd2;

    reg [1:0] state;
    reg [1:0] next_state;

    reg [2:0] current_balance;
    reg [2:0] coin_value;
    reg [2:0] total_value;

    // State register with synchronous reset
    always @(posedge clk) begin
        if (rst)
            state <= BAL_0;
        else
            state <= next_state;
    end

    // Next-state logic and output logic
    always @(*) begin
        // Defaults
        next_state      = state;
        gate            = 1'b0;
        change          = 1'b0;
        current_balance = 3'd0;
        coin_value      = 3'd0;
        total_value     = 3'd0;

        // Decode current balance from state
        case (state)
            BAL_0: current_balance = 3'd0;
            BAL_1: current_balance = 3'd1;
            BAL_2: current_balance = 3'd2;
            default: current_balance = 3'd0;
        endcase

        // Decode coin input
        case (coin)
            2'b00: coin_value = 3'd0;
            2'b01: coin_value = 3'd1;
            2'b10: coin_value = 3'd2;
            default: coin_value = 3'd0; // Treat invalid input as no coin
        endcase

        // Total inserted money available this cycle
        total_value = current_balance + coin_value;

        // Valid ticket prices are 1, 2, and 3 yuan
        if ((ticket >= 2'd1) && (ticket <= 2'd3)) begin
            // If enough money has been inserted, open gate and return change if needed
            if (total_value >= ticket) begin
                gate       = 1'b1;
                change     = (total_value > ticket) ? 1'b1 : 1'b0;
                next_state = BAL_0;
            end
            else begin
                // Not enough money yet; store accumulated balance
                case (total_value)
                    3'd0: next_state = BAL_0;
                    3'd1: next_state = BAL_1;
                    default: next_state = BAL_2; // total_value can only be 2 here for valid tickets
                endcase
            end
        end
        else begin
            // Invalid ticket price: do not vend, retain/saturate balance safely
            gate   = 1'b0;
            change = 1'b0;
            case (total_value)
                3'd0: next_state = BAL_0;
                3'd1: next_state = BAL_1;
                default: next_state = BAL_2;
            endcase
        end
    end

endmodule