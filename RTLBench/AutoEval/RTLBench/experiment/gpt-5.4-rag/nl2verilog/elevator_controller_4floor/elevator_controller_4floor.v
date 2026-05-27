module elevator_controller_4floor (
    input             clk,
    input             rst,
    input      [3:0]  floor_req,
    input      [1:0]  cur_floor,
    output reg        door,
    output reg [1:0]  next_floor,
    output reg        dir
);

    // Internal combinational signals for next output values
    reg       door_n;
    reg [1:0] next_floor_n;
    reg       dir_n;

    // Combinational request selection logic
    // Priority rule:
    // 1) If there is a request on the current floor, open the door.
    // 2) Otherwise, choose the nearest higher requested floor.
    // 3) If no higher floor is requested, choose the nearest lower requested floor.
    // 4) If no requests exist, remain at the current floor with door closed.
    always @(*) begin
        // Default values
        door_n       = 1'b0;
        next_floor_n = cur_floor;
        dir_n        = 1'b0;

        case (cur_floor)
            2'd0: begin
                if (floor_req[0]) begin
                    door_n       = 1'b1;
                    next_floor_n = 2'd0;
                    dir_n        = 1'b0;
                end
                else if (floor_req[1]) begin
                    next_floor_n = 2'd1;
                    dir_n        = 1'b1;
                end
                else if (floor_req[2]) begin
                    next_floor_n = 2'd2;
                    dir_n        = 1'b1;
                end
                else if (floor_req[3]) begin
                    next_floor_n = 2'd3;
                    dir_n        = 1'b1;
                end
            end

            2'd1: begin
                if (floor_req[1]) begin
                    door_n       = 1'b1;
                    next_floor_n = 2'd1;
                    dir_n        = 1'b0;
                end
                else if (floor_req[2]) begin
                    next_floor_n = 2'd2;
                    dir_n        = 1'b1;
                end
                else if (floor_req[3]) begin
                    next_floor_n = 2'd3;
                    dir_n        = 1'b1;
                end
                else if (floor_req[0]) begin
                    next_floor_n = 2'd0;
                    dir_n        = 1'b0;
                end
            end

            2'd2: begin
                if (floor_req[2]) begin
                    door_n       = 1'b1;
                    next_floor_n = 2'd2;
                    dir_n        = 1'b0;
                end
                else if (floor_req[3]) begin
                    next_floor_n = 2'd3;
                    dir_n        = 1'b1;
                end
                else if (floor_req[1]) begin
                    next_floor_n = 2'd1;
                    dir_n        = 1'b0;
                end
                else if (floor_req[0]) begin
                    next_floor_n = 2'd0;
                    dir_n        = 1'b0;
                end
            end

            2'd3: begin
                if (floor_req[3]) begin
                    door_n       = 1'b1;
                    next_floor_n = 2'd3;
                    dir_n        = 1'b0;
                end
                else if (floor_req[2]) begin
                    next_floor_n = 2'd2;
                    dir_n        = 1'b0;
                end
                else if (floor_req[1]) begin
                    next_floor_n = 2'd1;
                    dir_n        = 1'b0;
                end
                else if (floor_req[0]) begin
                    next_floor_n = 2'd0;
                    dir_n        = 1'b0;
                end
            end

            default: begin
                door_n       = 1'b0;
                next_floor_n = 2'd0;
                dir_n        = 1'b0;
            end
        endcase
    end

    // Registered outputs
    always @(posedge clk or posedge rst) begin
        if (rst) begin
            door       <= 1'b0;
            next_floor <= 2'd0;
            dir        <= 1'b0;
        end
        else begin
            door       <= door_n;
            next_floor <= next_floor_n;
            dir        <= dir_n;
        end
    end

endmodule