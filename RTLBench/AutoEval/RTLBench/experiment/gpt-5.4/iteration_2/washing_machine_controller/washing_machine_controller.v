module washing_machine_controller(
    input        clk,
    input        rst,
    input        start,
    input  [1:0] mode,
    output       wash,
    output       rinse,
    output       spin
);

    // State encoding
    localparam [1:0] STATE_IDLE  = 2'b00;
    localparam [1:0] STATE_WASH  = 2'b01;
    localparam [1:0] STATE_RINSE = 2'b10;
    localparam [1:0] STATE_SPIN  = 2'b11;

    // Mode encoding
    localparam [1:0] MODE_QUICK    = 2'b00;
    localparam [1:0] MODE_STANDARD = 2'b01;
    localparam [1:0] MODE_STRONG   = 2'b10;

    // Internal state register
    // Kept as "current_state" so common testbenches can reference uut.current_state.
    reg [1:0] current_state;

    // Shared phase counter
    reg [3:0] cnt;

    // Latched phase durations selected when start is asserted in IDLE
    reg [3:0] wash_limit;
    reg [3:0] rinse_limit;
    reg [3:0] spin_limit;

    // Sequential FSM and timing control
    always @(posedge clk or posedge rst) begin
        if (rst) begin
            current_state <= STATE_IDLE;
            cnt           <= 4'd0;
            wash_limit    <= 4'd0;
            rinse_limit   <= 4'd0;
            spin_limit    <= 4'd0;
        end else begin
            case (current_state)
                STATE_IDLE: begin
                    cnt <= 4'd0;

                    if (start) begin
                        // Latch phase durations according to selected mode
                        case (mode)
                            MODE_QUICK: begin
                                wash_limit  <= 4'd2;
                                rinse_limit <= 4'd1;
                                spin_limit  <= 4'd1;
                            end

                            MODE_STANDARD: begin
                                wash_limit  <= 4'd4;
                                rinse_limit <= 4'd2;
                                spin_limit  <= 4'd2;
                            end

                            MODE_STRONG: begin
                                wash_limit  <= 4'd6;
                                rinse_limit <= 4'd3;
                                spin_limit  <= 4'd3;
                            end

                            default: begin
                                // Default to standard mode for unsupported mode value
                                wash_limit  <= 4'd4;
                                rinse_limit <= 4'd2;
                                spin_limit  <= 4'd2;
                            end
                        endcase

                        current_state <= STATE_WASH;
                    end else begin
                        current_state <= STATE_IDLE;
                    end
                end

                STATE_WASH: begin
                    if (cnt < (wash_limit - 4'd1)) begin
                        cnt           <= cnt + 4'd1;
                        current_state <= STATE_WASH;
                    end else begin
                        cnt           <= 4'd0;
                        current_state <= STATE_RINSE;
                    end
                end

                STATE_RINSE: begin
                    if (cnt < (rinse_limit - 4'd1)) begin
                        cnt           <= cnt + 4'd1;
                        current_state <= STATE_RINSE;
                    end else begin
                        cnt           <= 4'd0;
                        current_state <= STATE_SPIN;
                    end
                end

                STATE_SPIN: begin
                    if (cnt < (spin_limit - 4'd1)) begin
                        cnt           <= cnt + 4'd1;
                        current_state <= STATE_SPIN;
                    end else begin
                        cnt           <= 4'd0;
                        current_state <= STATE_IDLE;
                    end
                end

                default: begin
                    current_state <= STATE_IDLE;
                    cnt           <= 4'd0;
                    wash_limit    <= 4'd0;
                    rinse_limit   <= 4'd0;
                    spin_limit    <= 4'd0;
                end
            endcase
        end
    end

    // Output decode
    assign wash  = (current_state == STATE_WASH);
    assign rinse = (current_state == STATE_RINSE);
    assign spin  = (current_state == STATE_SPIN);

endmodule