module rice_cooker_controller (
    input        clk,
    input        rst,
    input  [1:0] mode,       // 2'b00: cook, 2'b01: keep warm, 2'b10: porridge
    input        start,
    output reg   heater,
    output reg   keep_warm,
    output reg   done
);

    // State encoding
    localparam [2:0]
        S_IDLE          = 3'd0,
        S_COOK          = 3'd1,
        S_PORRIDGE      = 3'd2,
        S_KEEP_WARM     = 3'd3,
        S_AUTO_WARM     = 3'd4;

    // Programmable operation times
    // These values can be adjusted as needed for the target system.
    localparam [15:0] COOK_TIME     = 16'd50000;
    localparam [15:0] PORRIDGE_TIME = 16'd80000;

    reg [2:0]  state, next_state;
    reg [15:0] timer_cnt;

    // Sequential state register
    always @(posedge clk or posedge rst) begin
        if (rst) begin
            state <= S_IDLE;
        end else begin
            state <= next_state;
        end
    end

    // Timer counter
    always @(posedge clk or posedge rst) begin
        if (rst) begin
            timer_cnt <= 16'd0;
        end else begin
            case (state)
                S_COOK: begin
                    if (timer_cnt < COOK_TIME)
                        timer_cnt <= timer_cnt + 16'd1;
                    else
                        timer_cnt <= timer_cnt;
                end

                S_PORRIDGE: begin
                    if (timer_cnt < PORRIDGE_TIME)
                        timer_cnt <= timer_cnt + 16'd1;
                    else
                        timer_cnt <= timer_cnt;
                end

                default: begin
                    timer_cnt <= 16'd0;
                end
            endcase
        end
    end

    // Next-state logic
    always @(*) begin
        next_state = state;

        case (state)
            S_IDLE: begin
                if (start) begin
                    case (mode)
                        2'b00: next_state = S_COOK;
                        2'b01: next_state = S_KEEP_WARM;
                        2'b10: next_state = S_PORRIDGE;
                        default: next_state = S_IDLE;
                    endcase
                end else begin
                    next_state = S_IDLE;
                end
            end

            S_COOK: begin
                if (timer_cnt >= COOK_TIME)
                    next_state = S_AUTO_WARM;
                else
                    next_state = S_COOK;
            end

            S_PORRIDGE: begin
                if (timer_cnt >= PORRIDGE_TIME)
                    next_state = S_AUTO_WARM;
                else
                    next_state = S_PORRIDGE;
            end

            S_KEEP_WARM: begin
                next_state = S_KEEP_WARM;
            end

            S_AUTO_WARM: begin
                next_state = S_AUTO_WARM;
            end

            default: begin
                next_state = S_IDLE;
            end
        endcase
    end

    // Output logic
    always @(*) begin
        // Default outputs
        heater    = 1'b0;
        keep_warm = 1'b0;
        done      = 1'b0;

        case (state)
            S_IDLE: begin
                heater    = 1'b0;
                keep_warm = 1'b0;
                done      = 1'b0;
            end

            S_COOK: begin
                heater    = 1'b1;
                keep_warm = 1'b0;
                done      = 1'b0;
            end

            S_PORRIDGE: begin
                heater    = 1'b1;
                keep_warm = 1'b0;
                done      = 1'b0;
            end

            S_KEEP_WARM: begin
                heater    = 1'b0;
                keep_warm = 1'b1;
                done      = 1'b0;
            end

            S_AUTO_WARM: begin
                heater    = 1'b0;
                keep_warm = 1'b1;
                done      = 1'b1;
            end

            default: begin
                heater    = 1'b0;
                keep_warm = 1'b0;
                done      = 1'b0;
            end
        endcase
    end

endmodule