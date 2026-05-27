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
    localparam [1:0] MODE_COOK     = 2'b00;
    localparam [1:0] MODE_KEEPWARM = 2'b01;
    localparam [1:0] MODE_PORRIDGE = 2'b10;

    // State encoding
    localparam [2:0] STATE_IDLE      = 3'd0;
    localparam [2:0] STATE_COOK      = 3'd1;
    localparam [2:0] STATE_PORRIDGE  = 3'd2;
    localparam [2:0] STATE_KEEPWARM  = 3'd3;
    localparam [2:0] STATE_DONE      = 3'd4;

    // Programmable cooking durations in clock cycles
    parameter [31:0] COOK_TIME     = 32'd100000;
    parameter [31:0] PORRIDGE_TIME = 32'd150000;

    reg [2:0]  state, next_state;
    reg [31:0] timer_cnt;

    // State register and timer counter
    always @(posedge clk or posedge rst) begin
        if (rst) begin
            state     <= STATE_IDLE;
            timer_cnt <= 32'd0;
        end else begin
            state <= next_state;

            case (state)
                STATE_IDLE: begin
                    timer_cnt <= 32'd0;
                end

                STATE_COOK: begin
                    if (timer_cnt < COOK_TIME)
                        timer_cnt <= timer_cnt + 32'd1;
                    else
                        timer_cnt <= timer_cnt;
                end

                STATE_PORRIDGE: begin
                    if (timer_cnt < PORRIDGE_TIME)
                        timer_cnt <= timer_cnt + 32'd1;
                    else
                        timer_cnt <= timer_cnt;
                end

                default: begin
                    timer_cnt <= 32'd0;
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
                        MODE_COOK:     next_state = STATE_COOK;
                        MODE_KEEPWARM: next_state = STATE_KEEPWARM;
                        MODE_PORRIDGE: next_state = STATE_PORRIDGE;
                        default:       next_state = STATE_COOK;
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
                // After signaling completion, automatically switch to keep-warm mode
                next_state = STATE_KEEPWARM;
            end

            STATE_KEEPWARM: begin
                next_state = STATE_KEEPWARM;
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
            STATE_IDLE: begin
                heater    = 1'b0;
                keep_warm = 1'b0;
                done      = 1'b0;
            end

            STATE_COOK: begin
                heater    = 1'b1;
                keep_warm = 1'b0;
                done      = 1'b0;
            end

            STATE_PORRIDGE: begin
                heater    = 1'b1;
                keep_warm = 1'b0;
                done      = 1'b0;
            end

            STATE_KEEPWARM: begin
                heater    = 1'b0;
                keep_warm = 1'b1;
                done      = 1'b0;
            end

            STATE_DONE: begin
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