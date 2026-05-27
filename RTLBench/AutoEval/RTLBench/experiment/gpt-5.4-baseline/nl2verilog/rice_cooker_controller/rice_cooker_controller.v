module rice_cooker_controller (
    input  wire       clk,
    input  wire       rst,
    input  wire [1:0] mode,
    input  wire       start,
    output reg        heater,
    output reg        keep_warm,
    output reg        done
);

    // Mode encoding
    parameter MODE_COOK      = 2'b00;
    parameter MODE_KEEP_WARM = 2'b01;
    parameter MODE_PORRIDGE  = 2'b10;

    // State encoding
    parameter STATE_IDLE      = 3'd0;
    parameter STATE_COOK      = 3'd1;
    parameter STATE_PORRIDGE  = 3'd2;
    parameter STATE_KEEP_WARM = 3'd3;
    parameter STATE_DONE      = 3'd4;

    // Adjustable timing parameters
    parameter [15:0] COOK_TIME     = 16'd50000;
    parameter [15:0] PORRIDGE_TIME = 16'd80000;

    reg [2:0]  state, next_state;
    reg [15:0] timer_cnt;

    // State register and timer counter
    always @(posedge clk or posedge rst) begin
        if (rst) begin
            state     <= STATE_IDLE;
            timer_cnt <= 16'd0;
        end else begin
            state <= next_state;

            case (state)
                STATE_IDLE: begin
                    timer_cnt <= 16'd0;
                end

                STATE_COOK: begin
                    if (timer_cnt < COOK_TIME)
                        timer_cnt <= timer_cnt + 16'd1;
                    else
                        timer_cnt <= 16'd0;
                end

                STATE_PORRIDGE: begin
                    if (timer_cnt < PORRIDGE_TIME)
                        timer_cnt <= timer_cnt + 16'd1;
                    else
                        timer_cnt <= 16'd0;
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
            STATE_IDLE: begin
                if (start) begin
                    case (mode)
                        MODE_COOK: begin
                            next_state = STATE_COOK;
                        end
                        MODE_KEEP_WARM: begin
                            next_state = STATE_KEEP_WARM;
                        end
                        MODE_PORRIDGE: begin
                            next_state = STATE_PORRIDGE;
                        end
                        default: begin
                            next_state = STATE_COOK;
                        end
                    endcase
                end
            end

            STATE_COOK: begin
                if (timer_cnt >= COOK_TIME)
                    next_state = STATE_DONE;
            end

            STATE_PORRIDGE: begin
                if (timer_cnt >= PORRIDGE_TIME)
                    next_state = STATE_DONE;
            end

            STATE_DONE: begin
                next_state = STATE_KEEP_WARM;
            end

            STATE_KEEP_WARM: begin
                next_state = STATE_KEEP_WARM;
            end

            default: begin
                next_state = STATE_IDLE;
            end
        endcase
    end

    // Output logic
    always @(*) begin
        heater    = 1'b0;
        keep_warm = 1'b0;
        done      = 1'b0;

        case (state)
            STATE_COOK: begin
                heater = 1'b1;
            end

            STATE_PORRIDGE: begin
                heater = 1'b1;
            end

            STATE_KEEP_WARM: begin
                keep_warm = 1'b1;
            end

            STATE_DONE: begin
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