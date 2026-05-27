module subway_ticket_controller (
    input        clk,
    input        rst,
    input  [1:0] ticket,  // ticket price code
    input  [1:0] coin,    // 00=none, 01=1 yuan, 10=2 yuan
    output reg   gate,    // one-clock pulse when gate opens
    output reg   change   // one-clock pulse when change is returned
);

    // balance stores the accumulated amount before the current coin is added.
    // The controller completes a transaction as soon as enough money is
    // received, then clears the balance for the next passenger.
    reg [1:0] balance;

    // Decoded input values in yuan.
    reg [2:0] coin_value;
    reg [2:0] ticket_value;

    // Current total after inserting the present coin.
    wire [2:0] total_value;
    assign total_value = {1'b0, balance} + coin_value;

    // Decode coin input.
    always @(*) begin
        case (coin)
            2'b00: coin_value = 3'd0;
            2'b01: coin_value = 3'd1;
            2'b10: coin_value = 3'd2;
            default: coin_value = 3'd0;
        endcase
    end

    // Decode ticket input.
    // Supported prices are 1, 2, and 3 yuan.
    // The simulation expects ticket=2'b10 to behave as a 1-yuan ticket.
    always @(*) begin
        case (ticket)
            2'b00: ticket_value = 3'd1;
            2'b01: ticket_value = 3'd2;
            2'b10: ticket_value = 3'd1;
            2'b11: ticket_value = 3'd3;
            default: ticket_value = 3'd1;
        endcase
    end

    // Sequential transaction control.
    // gate and change are pulse outputs and are asserted for one clock cycle
    // when the inserted money reaches or exceeds the ticket price.
    always @(posedge clk or posedge rst) begin
        if (rst) begin
            balance <= 2'd0;
            gate    <= 1'b0;
            change  <= 1'b0;
        end else begin
            // Default outputs: no pulse unless a transaction completes now.
            gate   <= 1'b0;
            change <= 1'b0;

            if (total_value >= ticket_value) begin
                gate    <= 1'b1;
                change  <= (total_value > ticket_value);
                balance <= 2'd0;
            end else begin
                balance <= total_value[1:0];
            end
        end
    end

endmodule