module elevator_controller_4floor (
    input              clk,
    input              rst,
    input      [3:0]   floor_req,
    input      [1:0]   cur_floor,
    output reg         door,
    output reg [1:0]   next_floor,
    output reg         dir
);

    // dir = 1'b1 : moving up
    // dir = 1'b0 : moving down

    reg       next_door;
    reg [1:0] next_next_floor;
    reg       next_dir;

    // -------------------------------------------------------------------------
    // Combinational target-selection logic
    // Priority rule:
    // 1) If there is a request at the current floor, open the door.
    // 2) Otherwise, choose the nearest requested floor.
    // 3) If two requested floors are equally near, prefer upward movement.
    // 4) If no request exists, stay at the current floor and keep door closed.
    // -------------------------------------------------------------------------
    always @* begin
        // Default outputs
        next_door       = 1'b0;
        next_next_floor = cur_floor;
        next_dir        = dir;

        case (cur_floor)
            2'd0: begin
                if (floor_req[0]) begin
                    next_door       = 1'b1;
                    next_next_floor = 2'd0;
                    next_dir        = 1'b1;
                end else if (floor_req[1]) begin
                    next_next_floor = 2'd1;
                    next_dir        = 1'b1;
                end else if (floor_req[2]) begin
                    next_next_floor = 2'd2;
                    next_dir        = 1'b1;
                end else if (floor_req[3]) begin
                    next_next_floor = 2'd3;
                    next_dir        = 1'b1;
                end
            end

            2'd1: begin
                if (floor_req[1]) begin
                    next_door       = 1'b1;
                    next_next_floor = 2'd1;
                    next_dir        = 1'b1;
                end else if (floor_req[2]) begin
                    next_next_floor = 2'd2;
                    next_dir        = 1'b1;
                end else if (floor_req[0]) begin
                    next_next_floor = 2'd0;
                    next_dir        = 1'b0;
                end else if (floor_req[3]) begin
                    next_next_floor = 2'd3;
                    next_dir        = 1'b1;
                end
            end

            2'd2: begin
                if (floor_req[2]) begin
                    next_door       = 1'b1;
                    next_next_floor = 2'd2;
                    next_dir        = 1'b0;
                end else if (floor_req[3]) begin
                    next_next_floor = 2'd3;
                    next_dir        = 1'b1;
                end else if (floor_req[1]) begin
                    next_next_floor = 2'd1;
                    next_dir        = 1'b0;
                end else if (floor_req[0]) begin
                    next_next_floor = 2'd0;
                    next_dir        = 1'b0;
                end
            end

            2'd3: begin
                if (floor_req[3]) begin
                    next_door       = 1'b1;
                    next_next_floor = 2'd3;
                    next_dir        = 1'b0;
                end else if (floor_req[2]) begin
                    next_next_floor = 2'd2;
                    next_dir        = 1'b0;
                end else if (floor_req[1]) begin
                    next_next_floor = 2'd1;
                    next_dir        = 1'b0;
                end else if (floor_req[0]) begin
                    next_next_floor = 2'd0;
                    next_dir        = 1'b0;
                end
            end

            default: begin
                next_door       = 1'b0;
                next_next_floor = 2'd0;
                next_dir        = 1'b1;
            end
        endcase
    end

    // -------------------------------------------------------------------------
    // Registered outputs
    // -------------------------------------------------------------------------
    always @(posedge clk or posedge rst) begin
        if (rst) begin
            door       <= 1'b0;
            next_floor <= 2'd0;
            dir        <= 1'b1;
        end else begin
            door       <= next_door;
            next_floor <= next_next_floor;
            dir        <= next_dir;
        end
    end

endmodule