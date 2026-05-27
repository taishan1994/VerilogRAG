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
// Outputs are updated in the clocked process so that each state is
// displayed for a full clock cycle, matching the expected simulation
// behavior.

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

    // State and output registers with synchronous reset
    always @(posedge clk) begin
        if (rst) begin
            state  <= S_RED;
            red    <= 3'b111;
            yellow <= 3'b000;
            green  <= 3'b000;
        end else begin
            case (state)
                S_RED: begin
                    red    <= 3'b111;
                    yellow <= 3'b000;
                    green  <= 3'b000;
                    state  <= S_GREEN;
                end

                S_GREEN: begin
                    red    <= 3'b000;
                    yellow <= 3'b000;
                    green  <= 3'b111;
                    state  <= S_YELLOW;
                end

                S_YELLOW: begin
                    red    <= 3'b000;
                    yellow <= 3'b111;
                    green  <= 3'b000;
                    state  <= S_RED;
                end

                default: begin
                    red    <= 3'b111;
                    yellow <= 3'b000;
                    green  <= 3'b000;
                    state  <= S_RED;
                end
            endcase
        end
    end

endmodule