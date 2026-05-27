module rice_cooker_controller (
    input        clk,
    input        rst,
    input  [1:0] mode,   // 2'b00: cook, 2'b01: keep warm, 2'b10: porridge
    input        start,
    output reg   heater,
    output reg   keep_warm,
    output reg   done
);

    // State encoding
    localparam [2:0]
        S_IDLE        = 3'd0,
        S_COOK        = 3'd1,
        S_MANUAL_WARM = 3'd2,
        S_PORRIDGE    = 3'd3,
        S_AUTO_WARM   = 3'd4,
        S_DONE        = 3'd5;

    // Short timing values for simulation/demo
    localparam [7:0] COOK_TIME      = 8'd4;
    localparam [7:0] PORRIDGE_TIME  = 8'd6;
    localparam [7:0] AUTO_WARM_TIME = 8'd2;

    reg [2:0] state, next_state;
    reg [7:0] timer_cnt, next_timer_cnt;

    // Sequential registers
    always @(posedge clk or posedge rst) begin
        if (rst) begin
            state     <= S_IDLE;
            timer_cnt <= 8'd0;
        end else begin
            state     <= next_state;
            timer_cnt <= next_timer_cnt;
        end
    end

    // Next-state and timer logic
    always @(*) begin
        // Hold values by default
        next_state     = state;
        next_timer_cnt = timer_cnt;

        case (state)
            S_IDLE: begin
                next_timer_cnt = 8'd0;

                // Manual keep-warm is level-controlled by mode.
                // Cook and porridge require start to begin.
                case (mode)
                    2'b01: next_state = S_MANUAL_WARM;
                    2'b00: begin
                        if (start)
                            next_state = S_COOK;
                        else
                            next_state = S_IDLE;
                    end
                    2'b10: begin
                        if (start)
                            next_state = S_PORRIDGE;
                        else
                            next_state = S_IDLE;
                    end
                    default: next_state = S_IDLE;
                endcase
            end

            S_COOK: begin
                if (timer_cnt >= (COOK_TIME - 8'd1)) begin
                    next_state     = S_AUTO_WARM;
                    next_timer_cnt = 8'd0;
                end else begin
                    next_state     = S_COOK;
                    next_timer_cnt = timer_cnt + 8'd1;
                end
            end

            S_PORRIDGE: begin
                if (timer_cnt >= (PORRIDGE_TIME - 8'd1)) begin
                    next_state     = S_AUTO_WARM;
                    next_timer_cnt = 8'd0;
                end else begin
                    next_state     = S_PORRIDGE;
                    next_timer_cnt = timer_cnt + 8'd1;
                end
            end

            S_MANUAL_WARM: begin
                next_timer_cnt = 8'd0;
                if (mode == 2'b01)
                    next_state = S_MANUAL_WARM;
                else
                    next_state = S_IDLE;
            end

            S_AUTO_WARM: begin
                if (timer_cnt >= (AUTO_WARM_TIME - 8'd1)) begin
                    next_state     = S_DONE;
                    next_timer_cnt = 8'd0;
                end else begin
                    next_state     = S_AUTO_WARM;
                    next_timer_cnt = timer_cnt + 8'd1;
                end
            end

            S_DONE: begin
                // done is asserted for one clock cycle
                next_state     = S_IDLE;
                next_timer_cnt = 8'd0;
            end

            default: begin
                next_state     = S_IDLE;
                next_timer_cnt = 8'd0;
            end
        endcase
    end

    // Output logic
    always @(*) begin
        heater    = 1'b0;
        keep_warm = 1'b0;
        done      = 1'b0;

        case (state)
            S_COOK: begin
                heater = 1'b1;
            end

            S_PORRIDGE: begin
                heater = 1'b1;
            end

            S_MANUAL_WARM: begin
                // Guard with mode so output drops immediately
                // when keep-warm mode is deselected.
                if (mode == 2'b01)
                    keep_warm = 1'b1;
            end

            S_AUTO_WARM: begin
                keep_warm = 1'b1;
            end

            S_DONE: begin
                done = 1'b1;
            end

            default: begin
                heater    = 1'b0;
                keep_warm = 1'b0;
                done      = 1'b0;
            end
        endcase
    end

endmodule