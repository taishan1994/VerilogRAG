module traffic_light (
    input  wire       clk,
    input  wire       rst,
    output reg [2:0]  red,
    output reg [2:0]  yellow,
    output reg [2:0]  green
);

    // State encoding
    parameter S_GREEN  = 2'b00;
    parameter S_YELLOW = 2'b01;
    parameter S_RED    = 2'b10;

    reg [1:0] state;

    // State transition logic with asynchronous reset
    always @(posedge clk or posedge rst) begin
        if (rst)
            state <= S_RED;
        else begin
            case (state)
                S_RED:    state <= S_GREEN;
                S_GREEN:  state <= S_YELLOW;
                S_YELLOW: state <= S_RED;
                default:  state <= S_RED;
            endcase
        end
    end

    // Output decode logic
    always @(*) begin
        // Default outputs
        red    = 3'b000;
        yellow = 3'b000;
        green  = 3'b000;

        case (state)
            S_RED: begin
                red    = 3'b111;
                yellow = 3'b000;
                green  = 3'b000;
            end

            S_GREEN: begin
                red    = 3'b000;
                yellow = 3'b000;
                green  = 3'b111;
            end

            S_YELLOW: begin
                red    = 3'b000;
                yellow = 3'b111;
                green  = 3'b000;
            end

            default: begin
                red    = 3'b111;
                yellow = 3'b000;
                green  = 3'b000;
            end
        endcase
    end

endmodule