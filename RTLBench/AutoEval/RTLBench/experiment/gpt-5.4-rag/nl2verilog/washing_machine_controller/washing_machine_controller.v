module washing_machine_controller (
    input        clk,
    input        rst,
    input        start,
    input  [1:0] mode,
    output reg   wash,
    output reg   rinse,
    output reg   spin
);

    // State encoding
    localparam [1:0] IDLE       = 2'b00,
                     WASH_STATE = 2'b01,
                     RINSE_STATE= 2'b10,
                     SPIN_STATE = 2'b11;

    // Supported mode encoding
    localparam [1:0] MODE_QUICK    = 2'b00,
                     MODE_STANDARD = 2'b01,
                     MODE_STRONG   = 2'b10;

    reg [1:0] state;
    reg [1:0] active_mode;
    reg [3:0] cnt;

    reg [3:0] wash_limit;
    reg [3:0] rinse_limit;
    reg [3:0] spin_limit;

    // Select cycle duration based on latched mode
    always @(*) begin
        case (active_mode)
            MODE_QUICK: begin
                wash_limit  = 4'd2;
                rinse_limit = 4'd1;
                spin_limit  = 4'd2;
            end

            MODE_STANDARD: begin
                wash_limit  = 4'd4;
                rinse_limit = 4'd2;
                spin_limit  = 4'd3;
            end

            MODE_STRONG: begin
                wash_limit  = 4'd6;
                rinse_limit = 4'd3;
                spin_limit  = 4'd4;
            end

            default: begin
                wash_limit  = 4'd4;
                rinse_limit = 4'd2;
                spin_limit  = 4'd3;
            end
        endcase
    end

    // State machine and counter logic
    always @(posedge clk or posedge rst) begin
        if (rst) begin
            state       <= IDLE;
            active_mode <= MODE_STANDARD;
            cnt         <= 4'd0;
        end else begin
            case (state)
                IDLE: begin
                    cnt <= 4'd0;
                    if (start) begin
                        active_mode <= mode;   // Latch mode at cycle start
                        state       <= WASH_STATE;
                    end else begin
                        state <= IDLE;
                    end
                end

                WASH_STATE: begin
                    if (cnt < (wash_limit - 1'b1)) begin
                        cnt   <= cnt + 1'b1;
                        state <= WASH_STATE;
                    end else begin
                        cnt   <= 4'd0;
                        state <= RINSE_STATE;
                    end
                end

                RINSE_STATE: begin
                    if (cnt < (rinse_limit - 1'b1)) begin
                        cnt   <= cnt + 1'b1;
                        state <= RINSE_STATE;
                    end else begin
                        cnt   <= 4'd0;
                        state <= SPIN_STATE;
                    end
                end

                SPIN_STATE: begin
                    if (cnt < (spin_limit - 1'b1)) begin
                        cnt   <= cnt + 1'b1;
                        state <= SPIN_STATE;
                    end else begin
                        cnt   <= 4'd0;
                        state <= IDLE;
                    end
                end

                default: begin
                    state       <= IDLE;
                    active_mode <= MODE_STANDARD;
                    cnt         <= 4'd0;
                end
            endcase
        end
    end

    // Output logic
    always @(*) begin
        wash  = 1'b0;
        rinse = 1'b0;
        spin  = 1'b0;

        case (state)
            WASH_STATE:  wash  = 1'b1;
            RINSE_STATE: rinse = 1'b1;
            SPIN_STATE:  spin  = 1'b1;
            default: begin
                wash  = 1'b0;
                rinse = 1'b0;
                spin  = 1'b0;
            end
        endcase
    end

endmodule