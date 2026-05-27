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
        S_AUTO_WARM     = 3'd4,
        S_DONE          = 3'd5;

    // Short operation times for simulation-friendly behavior.
    // These values avoid long waits and numeric truncation warnings.
    localparam [7:0] COOK_TIME      = 8'd4;
    localparam [7:0] PORRIDGE_TIME  = 8'd6;
    localparam [7:0] AUTO_WARM_TIME = 8'd2;

    reg [2:0] state, next_state;
    reg [7:0] timer_cnt;

    // State register
    always @(posedge clk or posedge rst) begin
        if (rst)
            state <= S_IDLE;
        else
            state <= next_state;
    end

    // Timer counter
    always @(posedge clk or posedge rst) begin
        if (rst) begin
            timer_cnt <= 8'd0;
        end else begin
            case (state)
                S_COOK: begin
                    if (timer_cnt < COOK_TIME - 1'b1)
                        timer_cnt <= timer_cnt + 8'd1;
                    else
                        timer_cnt <= timer_cnt;
                end

                S_PORRIDGE: begin
                    if (timer_cnt < PORRIDGE_TIME - 1'b1)
                        timer_cnt <= timer_cnt + 8'd1;
                    else
                        timer_cnt <= timer_cnt;
                end

                S_AUTO_WARM: begin
                    if (timer_cnt < AUTO_WARM_TIME - 1'b1)
                        timer_cnt <= timer_cnt + 8'd1;
                    else
                        timer_cnt <= timer_cnt;
                end

                default: begin
                    timer_cnt <= 8'd0;
                end
            endcase
        end
    end

    // Next-state logic
    always @(*) begin
        next_state = state;

        case (state)
            S_IDLE: begin
                // Keep-warm mode is level-controlled and does not require start.
                if (mode == 2'b01)
                    next_state = S_KEEP_WARM;
                else if (start) begin
                    case (mode)
                        2'b00: next_state = S_COOK;
                        2'b10: next_state = S_PORRIDGE;
                        default: next_state = S_IDLE;
                    endcase
                end else begin
                    next_state = S_IDLE;
                end
            end

            S_COOK: begin
                if (timer_cnt >= COOK_TIME - 1'b1)
                    next_state = S_AUTO_WARM;
                else
                    next_state = S_COOK;
            end

            S_PORRIDGE: begin
                if (timer_cnt >= PORRIDGE_TIME - 1'b1)
                    next_state = S_AUTO_WARM;
                else
                    next_state = S_PORRIDGE;
            end

            S_KEEP_WARM: begin
                // Remain warming while mode selects keep-warm.
                if (mode == 2'b01)
                    next_state = S_KEEP_WARM;
                else
                    next_state = S_IDLE;
            end

            S_AUTO_WARM: begin
                if (timer_cnt >= AUTO_WARM_TIME - 1'b1)
                    next_state = S_DONE;
                else
                    next_state = S_AUTO_WARM;
            end

            S_DONE: begin
                // Done is asserted for one cycle, then return according to mode.
                if (mode == 2'b01)
                    next_state = S_KEEP_WARM;
                else
                    next_state = S_IDLE;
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
                done      = 1'b0;
            end

            S_DONE: begin
                heater    = 1'b0;
                keep_warm = 1'b0;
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