// Traffic light controller
// Cycles through RED -> GREEN -> YELLOW -> RED

module traffic_light (
    input  wire       clk,
    input  wire       rst,
    output reg  [2:0] red,
    output reg  [2:0] yellow,
    output reg  [2:0] green
);

    // State encoding
    localparam [1:0] S_RED    = 2'b00;
    localparam [1:0] S_GREEN  = 2'b01;
    localparam [1:0] S_YELLOW = 2'b10;

    // Duration for each light state in clock cycles
    localparam [3:0] RED_TIME    = 4'd8;
    localparam [3:0] GREEN_TIME  = 4'd8;
    localparam [3:0] YELLOW_TIME = 4'd4;

    reg [1:0] state;
    reg [3:0] count;

    // State and timer update
    always @(posedge clk or posedge rst) begin
        if (rst) begin
            state <= S_RED;
            count <= 4'd0;
        end else begin
            case (state)
                S_RED: begin
                    if (count == RED_TIME - 1'b1) begin
                        state <= S_GREEN;
                        count <= 4'd0;
                    end else begin
                        count <= count + 1'b1;
                    end
                end

                S_GREEN: begin
                    if (count == GREEN_TIME - 1'b1) begin
                        state <= S_YELLOW;
                        count <= 4'd0;
                    end else begin
                        count <= count + 1'b1;
                    end
                end

                S_YELLOW: begin
                    if (count == YELLOW_TIME - 1'b1) begin
                        state <= S_RED;
                        count <= 4'd0;
                    end else begin
                        count <= count + 1'b1;
                    end
                end

                default: begin
                    state <= S_RED;
                    count <= 4'd0;
                end
            endcase
        end
    end

    // Output logic
    always @(*) begin
        // Default outputs OFF
        red    = 3'b000;
        yellow = 3'b000;
        green  = 3'b000;

        case (state)
            S_RED: begin
                red = 3'b111;
            end

            S_GREEN: begin
                green = 3'b111;
            end

            S_YELLOW: begin
                yellow = 3'b111;
            end

            default: begin
                red = 3'b111;
            end
        endcase
    end

endmodule