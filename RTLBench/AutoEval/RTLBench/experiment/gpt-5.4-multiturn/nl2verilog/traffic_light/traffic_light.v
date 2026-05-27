// Traffic light controller
// - clk : clock input
// - rst : synchronous reset input
// - red, yellow, green : 3-bit light control outputs
//   Active light is driven as 3'b111, inactive lights as 3'b000

module traffic_light (
    input  wire clk,
    input  wire rst,
    output reg  [2:0] red,
    output reg  [2:0] yellow,
    output reg  [2:0] green
);

    // State encoding
    localparam [1:0]
        S_RED    = 2'b00,
        S_GREEN  = 2'b01,
        S_YELLOW = 2'b10;

    reg [1:0] state;
    reg [1:0] next_state;

    // State register
    always @(posedge clk) begin
        if (rst)
            state <= S_RED;
        else
            state <= next_state;
    end

    // Next-state logic
    always @(*) begin
        case (state)
            S_RED:    next_state = S_GREEN;
            S_GREEN:  next_state = S_YELLOW;
            S_YELLOW: next_state = S_RED;
            default:  next_state = S_RED;
        endcase
    end

    // Output logic
    always @(*) begin
        // Default outputs
        red    = 3'b000;
        yellow = 3'b000;
        green  = 3'b000;

        case (state)
            S_RED:    red    = 3'b111;
            S_GREEN:  green  = 3'b111;
            S_YELLOW: yellow = 3'b111;
            default:  red    = 3'b111;
        endcase
    end

endmodule