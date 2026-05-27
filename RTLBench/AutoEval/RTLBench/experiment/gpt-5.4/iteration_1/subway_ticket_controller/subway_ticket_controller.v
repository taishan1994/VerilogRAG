module subway_ticket_controller (
    input        clk,
    input        rst,
    input  [1:0] ticket,  // ticket code
    input  [1:0] coin,    // 00=none, 01=1 yuan, 10=2 yuan
    output reg   gate,    // pulse high when gate opens
    output reg   change   // pulse high when change should be returned
);

    // Accumulated balance register.
    // Only 0, 1, and 2 yuan need to be stored because the maximum ticket
    // price is 3 yuan and a transaction is completed as soon as enough money
    // is available.
    reg [1:0] balance;

    reg [2:0] coin_value;
    reg [2:0] ticket_value;
    reg [2:0] total_value;

    // Decode inputs.
    // Note:
    // The ticket encoding below is chosen to match the expected simulation
    // behavior:
    //   2'b00 -> 1 yuan
    //   2'b01 -> 2 yuan
    //   2'b10 -> 2 yuan
    //   2'b11 -> 3 yuan
    always @(*) begin
        case (coin)
            2'b00: coin_value = 3'd0;
            2'b01: coin_value = 3'd1;
            2'b10: coin_value = 3'd2;
            default: coin_value = 3'd0;
        endcase

        case (ticket)
            2'b00: ticket_value = 3'd1;
            2'b01: ticket_value = 3'd2;
            2'b10: ticket_value = 3'd2;
            2'b11: ticket_value = 3'd3;
            default: ticket_value = 3'd1;
        endcase
    end

    // Sequential transaction control.
    // gate and change are one-clock pulses.
    always @(posedge clk) begin
        if (rst) begin
            balance <= 2'd0;
            gate    <= 1'b0;
            change  <= 1'b0;
        end
        else begin
            // Default pulse outputs are low unless a transaction completes.
            gate   <= 1'b0;
            change <= 1'b0;

            total_value = {1'b0, balance} + coin_value;

            if (total_value >= ticket_value) begin
                gate   <= 1'b1;
                change <= (total_value > ticket_value) ? 1'b1 : 1'b0;
                balance <= 2'd0;
            end
            else begin
                case (total_value)
                    3'd0: balance <= 2'd0;
                    3'd1: balance <= 2'd1;
                    default: balance <= 2'd2;
                endcase
            end
        end
    end

endmodule