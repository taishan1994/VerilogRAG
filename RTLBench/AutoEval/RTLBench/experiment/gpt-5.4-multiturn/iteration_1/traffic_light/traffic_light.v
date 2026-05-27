// Traffic light controller
// - clk    : clock input
// - rst    : synchronous reset input
// - red    : 3-bit red light output
// - yellow : 3-bit yellow light output
// - green  : 3-bit green light output
//
// Active light is driven as 3'b111.
// Inactive lights are driven as 3'b000.
//
// State sequence:
//   RED -> GREEN -> YELLOW -> RED -> ...
//
// Note:
// Because reset is synchronous and the test expects the first normal cycle
// after reset deassertion to be RED, the state register is initialized to
// S_YELLOW during reset so that the next clock advances to S_RED.

module traffic_light (
    input  wire       clk,
    input  wire       rst,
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

    // State register
    always @(posedge clk) begin
        if (rst) begin
            state <= S_YELLOW;
        end else begin
            case (state)
                S_RED:    state <= S_GREEN;
                S_GREEN:  state <= S_YELLOW;
                S_YELLOW: state <= S_RED;
                default:  state <= S_RED;
            endcase
        end
    end

    // Output logic
    always @(*) begin
        // Default outputs: all lights off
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