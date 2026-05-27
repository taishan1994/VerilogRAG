module rice_cooker_controller (
    input        clk,
    input        rst,
    input  [1:0] mode,
    input        start,
    output reg   heater,
    output reg   keep_warm,
    output reg   done
);

    // Mode encoding
    parameter [1:0] MODE_COOK      = 2'b00;
    parameter [1:0] MODE_KEEP_WARM = 2'b01;
    parameter [1:0] MODE_PORRIDGE  = 2'b10;

    // Simple programmable cooking durations
    // These values are example cycle counts and can be adjusted as needed.
    parameter [15:0] COOK_TIME     = 16'd1000;
    parameter [15:0] PORRIDGE_TIME = 16'd2000;

    // State encoding
    parameter [1:0] S_IDLE     = 2'b00;
    parameter [1:0] S_HEAT     = 2'b01;
    parameter [1:0] S_COMPLETE = 2'b10;
    parameter [1:0] S_WARM     = 2'b11;

    reg [1:0]  state, next_state;
    reg [15:0] timer, next_timer;

    // State and timer registers
    always @(posedge clk or posedge rst) begin
        if (rst) begin
            state <= S_IDLE;
            timer <= 16'd0;
        end else begin
            state <= next_state;
            timer <= next_timer;
        end
    end

    // Next-state and next-timer logic
    always @(*) begin
        // Default assignments
        next_state = state;
        next_timer = timer;

        case (state)
            S_IDLE: begin
                next_timer = 16'd0;
                if (start) begin
                    case (mode)
                        MODE_COOK: begin
                            next_state = S_HEAT;
                            next_timer = COOK_TIME;
                        end

                        MODE_KEEP_WARM: begin
                            next_state = S_WARM;
                            next_timer = 16'd0;
                        end

                        MODE_PORRIDGE: begin
                            next_state = S_HEAT;
                            next_timer = PORRIDGE_TIME;
                        end

                        default: begin
                            next_state = S_IDLE;
                            next_timer = 16'd0;
                        end
                    endcase
                end
            end

            S_HEAT: begin
                if (timer > 16'd1) begin
                    next_state = S_HEAT;
                    next_timer = timer - 16'd1;
                end else begin
                    next_state = S_COMPLETE;
                    next_timer = 16'd0;
                end
            end

            S_COMPLETE: begin
                // Assert done for one clock cycle, then enter keep-warm state
                next_state = S_WARM;
                next_timer = 16'd0;
            end

            S_WARM: begin
                // Remain in keep-warm mode until reset
                next_state = S_WARM;
                next_timer = 16'd0;
            end

            default: begin
                next_state = S_IDLE;
                next_timer = 16'd0;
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

            S_HEAT: begin
                heater    = 1'b1;
                keep_warm = 1'b0;
                done      = 1'b0;
            end

            S_COMPLETE: begin
                heater    = 1'b0;
                keep_warm = 1'b0;
                done      = 1'b1;
            end

            S_WARM: begin
                heater    = 1'b0;
                keep_warm = 1'b1;
                done      = 1'b0;
            end

            default: begin
                heater    = 1'b0;
                keep_warm = 1'b0;
                done      = 1'b0;
            end
        endcase
    end

endmodule