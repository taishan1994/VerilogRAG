module rice_cooker_controller (
    input  wire       clk,
    input  wire       rst,
    input  wire [1:0] mode,
    input  wire       start,
    output reg        heater,
    output reg        keep_warm,
    output reg        done
);

    //--------------------------------------------------------------------------
    // Mode encoding
    //--------------------------------------------------------------------------
    localparam [1:0] MODE_COOK      = 2'b00;
    localparam [1:0] MODE_KEEPWARM  = 2'b01;
    localparam [1:0] MODE_PORRIDGE  = 2'b10;
    localparam [1:0] MODE_INVALID   = 2'b11;

    //--------------------------------------------------------------------------
    // State encoding
    //--------------------------------------------------------------------------
    localparam [2:0] STATE_IDLE      = 3'd0;
    localparam [2:0] STATE_COOK      = 3'd1;
    localparam [2:0] STATE_PORRIDGE  = 3'd2;
    localparam [2:0] STATE_KEEPWARM  = 3'd3;
    localparam [2:0] STATE_DONE      = 3'd4;

    //--------------------------------------------------------------------------
    // Operation duration in clock cycles
    //--------------------------------------------------------------------------
    parameter [31:0] COOK_TIME      = 32'd5;
    parameter [31:0] PORRIDGE_TIME  = 32'd8;

    reg [2:0]  state;
    reg [2:0]  next_state;
    reg [31:0] timer_cnt;
    reg [1:0]  prev_mode;

    wire mode_changed;

    assign mode_changed = (mode != prev_mode);

    //--------------------------------------------------------------------------
    // State, timer, and previous-mode registers
    //--------------------------------------------------------------------------
    always @(posedge clk or posedge rst) begin
        if (rst) begin
            state     <= STATE_IDLE;
            timer_cnt <= 32'd0;
            prev_mode <= MODE_INVALID;
        end else begin
            state     <= next_state;
            prev_mode <= mode;

            // Timer runs only while actively cooking.
            // It is cleared whenever the state changes or when not in an
            // active heating state.
            if (state != next_state) begin
                timer_cnt <= 32'd0;
            end else begin
                case (state)
                    STATE_COOK: begin
                        if (timer_cnt < (COOK_TIME - 1))
                            timer_cnt <= timer_cnt + 32'd1;
                        else
                            timer_cnt <= timer_cnt;
                    end

                    STATE_PORRIDGE: begin
                        if (timer_cnt < (PORRIDGE_TIME - 1))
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
    end

    //--------------------------------------------------------------------------
    // Next-state logic
    //
    // Behavior:
    // - KEEPWARM mode takes effect immediately.
    // - COOK/PORRIDGE can start with either:
    //   1) a start pulse, or
    //   2) a new mode selection (mode changed into that mode).
    // - During cooking, switching mode to KEEPWARM changes state immediately.
    // - After completion, DONE is asserted for one cycle, then:
    //   * go to KEEPWARM if mode requests it
    //   * otherwise return to IDLE
    //--------------------------------------------------------------------------
    always @(*) begin
        next_state = state;

        case (state)
            STATE_IDLE: begin
                case (mode)
                    MODE_KEEPWARM: begin
                        next_state = STATE_KEEPWARM;
                    end

                    MODE_COOK: begin
                        if (start || mode_changed)
                            next_state = STATE_COOK;
                        else
                            next_state = STATE_IDLE;
                    end

                    MODE_PORRIDGE: begin
                        if (start || mode_changed)
                            next_state = STATE_PORRIDGE;
                        else
                            next_state = STATE_IDLE;
                    end

                    default: begin
                        next_state = STATE_IDLE;
                    end
                endcase
            end

            STATE_COOK: begin
                if (mode == MODE_KEEPWARM)
                    next_state = STATE_KEEPWARM;
                else if (mode == MODE_INVALID)
                    next_state = STATE_IDLE;
                else if (timer_cnt >= (COOK_TIME - 1))
                    next_state = STATE_DONE;
                else
                    next_state = STATE_COOK;
            end

            STATE_PORRIDGE: begin
                if (mode == MODE_KEEPWARM)
                    next_state = STATE_KEEPWARM;
                else if (mode == MODE_INVALID)
                    next_state = STATE_IDLE;
                else if (timer_cnt >= (PORRIDGE_TIME - 1))
                    next_state = STATE_DONE;
                else
                    next_state = STATE_PORRIDGE;
            end

            STATE_DONE: begin
                if (mode == MODE_KEEPWARM)
                    next_state = STATE_KEEPWARM;
                else
                    next_state = STATE_IDLE;
            end

            STATE_KEEPWARM: begin
                if (mode == MODE_KEEPWARM)
                    next_state = STATE_KEEPWARM;
                else
                    next_state = STATE_IDLE;
            end

            default: begin
                next_state = STATE_IDLE;
            end
        endcase
    end

    //--------------------------------------------------------------------------
    // Output logic
    //--------------------------------------------------------------------------
    always @(*) begin
        heater    = 1'b0;
        keep_warm = 1'b0;
        done      = 1'b0;

        if (rst) begin
            heater    = 1'b0;
            keep_warm = 1'b0;
            done      = 1'b0;
        end else begin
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
    end

endmodule