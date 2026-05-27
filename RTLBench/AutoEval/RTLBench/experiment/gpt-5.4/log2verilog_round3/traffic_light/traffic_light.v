module traffic_light (
    input  clk,
    input  rst,
    output reg [2:0] red,
    output reg [2:0] yellow,
    output reg [2:0] green
);

    // State encoding
    // S_INIT is used so that after reset the controller shows RED first,
    // and the first clock after reset still keeps the light RED.
    parameter S_INIT   = 2'b00;
    parameter S_RED    = 2'b01;
    parameter S_GREEN  = 2'b10;
    parameter S_YELLOW = 2'b11;

    reg [1:0] state;
    reg [1:0] next_state;

    // State register with asynchronous active-high reset
    always @(posedge clk or posedge rst) begin
        if (rst)
            state <= S_INIT;
        else
            state <= next_state;
    end

    // Next-state logic
    always @(*) begin
        case (state)
            S_INIT:   next_state = S_RED;
            S_RED:    next_state = S_GREEN;
            S_GREEN:  next_state = S_YELLOW;
            S_YELLOW: next_state = S_RED;
            default:  next_state = S_INIT;
        endcase
    end

    // Output logic
    // Each output is defined as a 3-bit bus to match the design requirement
    // and avoid width-mismatch warnings in simulation.
    always @(*) begin
        red    = 3'b000;
        yellow = 3'b000;
        green  = 3'b000;

        case (state)
            S_INIT:   red    = 3'b111;
            S_RED:    red    = 3'b111;
            S_GREEN:  green  = 3'b111;
            S_YELLOW: yellow = 3'b111;
            default:  red    = 3'b111;
        endcase
    end

endmodule