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
    localparam [1:0] ST_IDLE  = 2'b00;
    localparam [1:0] ST_WASH  = 2'b01;
    localparam [1:0] ST_RINSE = 2'b10;
    localparam [1:0] ST_SPIN  = 2'b11;

    reg [1:0] state;
    reg [3:0] step_count;
    reg [3:0] target_count;

    reg [3:0] wash_time;
    reg [3:0] rinse_time;
    reg [3:0] spin_time;

    // Mode-dependent timing selection
    // 00 = quick, 01 = standard, 10 = strong, 11 = standard(default)
    always @(*) begin
        case (mode)
            2'b00: begin
                wash_time  = 4'd2;
                rinse_time = 4'd1;
                spin_time  = 4'd1;
            end
            2'b01: begin
                wash_time  = 4'd4;
                rinse_time = 4'd2;
                spin_time  = 4'd2;
            end
            2'b10: begin
                wash_time  = 4'd6;
                rinse_time = 4'd3;
                spin_time  = 4'd3;
            end
            default: begin
                wash_time  = 4'd4;
                rinse_time = 4'd2;
                spin_time  = 4'd2;
            end
        endcase
    end

    // Sequential state and counter control
    always @(posedge clk or posedge rst) begin
        if (rst) begin
            state        <= ST_IDLE;
            step_count   <= 4'd0;
            target_count <= 4'd0;
        end else begin
            case (state)
                ST_IDLE: begin
                    step_count <= 4'd0;
                    if (start) begin
                        state        <= ST_WASH;
                        target_count <= wash_time;
                        step_count   <= 4'd1;
                    end
                end

                ST_WASH: begin
                    if (step_count >= target_count) begin
                        state        <= ST_RINSE;
                        target_count <= rinse_time;
                        step_count   <= 4'd1;
                    end else begin
                        step_count <= step_count + 4'd1;
                    end
                end

                ST_RINSE: begin
                    if (step_count >= target_count) begin
                        state        <= ST_SPIN;
                        target_count <= spin_time;
                        step_count   <= 4'd1;
                    end else begin
                        step_count <= step_count + 4'd1;
                    end
                end

                ST_SPIN: begin
                    if (step_count >= target_count) begin
                        state        <= ST_IDLE;
                        target_count <= 4'd0;
                        step_count   <= 4'd0;
                    end else begin
                        step_count <= step_count + 4'd1;
                    end
                end

                default: begin
                    state        <= ST_IDLE;
                    step_count   <= 4'd0;
                    target_count <= 4'd0;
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
            ST_WASH:  wash  = 1'b1;
            ST_RINSE: rinse = 1'b1;
            ST_SPIN:  spin  = 1'b1;
            default: begin
                wash  = 1'b0;
                rinse = 1'b0;
                spin  = 1'b0;
            end
        endcase
    end

endmodule