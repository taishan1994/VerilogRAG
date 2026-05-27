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

    reg [1:0] state;
    reg [3:0] cnt;

    // Latched cycle durations for the selected mode
    reg [3:0] wash_limit;
    reg [3:0] rinse_limit;
    reg [3:0] spin_limit;

    // Sequential state machine
    always @(posedge clk or posedge rst) begin
        if (rst) begin
            state       <= STATE_IDLE;
            cnt         <= 4'd0;
            wash_limit  <= 4'd0;
            rinse_limit <= 4'd0;
            spin_limit  <= 4'd0;
        end else begin
            case (state)
                STATE_IDLE: begin
                    cnt <= 4'd0;

                    if (start) begin
                        // Load phase durations based on selected mode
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
                                // Default to standard mode
                                wash_limit  <= 4'd4;
                                rinse_limit <= 4'd2;
                                spin_limit  <= 4'd2;
                            end
                        endcase

                        state <= STATE_WASH;
                    end else begin
                        state <= STATE_IDLE;
                    end
                end

                STATE_WASH: begin
                    if (cnt < (wash_limit - 4'd1)) begin
                        cnt   <= cnt + 4'd1;
                        state <= STATE_WASH;
                    end else begin
                        cnt   <= 4'd0;
                        state <= STATE_RINSE;
                    end
                end

                STATE_RINSE: begin
                    if (cnt < (rinse_limit - 4'd1)) begin
                        cnt   <= cnt + 4'd1;
                        state <= STATE_RINSE;
                    end else begin
                        cnt   <= 4'd0;
                        state <= STATE_SPIN;
                    end
                end

                STATE_SPIN: begin
                    if (cnt < (spin_limit - 4'd1)) begin
                        cnt   <= cnt + 4'd1;
                        state <= STATE_SPIN;
                    end else begin
                        cnt   <= 4'd0;
                        state <= STATE_IDLE;
                    end
                end

                default: begin
                    state       <= STATE_IDLE;
                    cnt         <= 4'd0;
                    wash_limit  <= 4'd0;
                    rinse_limit <= 4'd0;
                    spin_limit  <= 4'd0;
                end
            endcase
        end
    end

    // Output decode
    assign wash  = (state == STATE_WASH);
    assign rinse = (state == STATE_RINSE);
    assign spin  = (state == STATE_SPIN);

endmodule