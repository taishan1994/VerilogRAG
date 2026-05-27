module traffic_light (
    input  clk,
    input  rst,
    output reg red,
    output reg yellow,
    output reg green
);

    // State encoding
    parameter S_RED    = 2'b00;
    parameter S_GREEN  = 2'b01;
    parameter S_YELLOW = 2'b10;

    reg [1:0] state;
    reg [1:0] next_state;

    // State register with asynchronous active-high reset
    always @(posedge clk or posedge rst) begin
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
        red    = 1'b0;
        yellow = 1'b0;
        green  = 1'b0;

        case (state)
            S_RED:    red    = 1'b1;
            S_GREEN:  green  = 1'b1;
            S_YELLOW: yellow = 1'b1;
            default:  red    = 1'b1;
        endcase
    end

endmodule