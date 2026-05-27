module elevator_controller_4floor (
    input              clk,
    input              rst,
    input      [3:0]   floor_req,
    input      [1:0]   cur_floor,
    output reg         door,
    output reg [1:0]   next_floor,
    output reg         dir
);

    // Pending floor requests storage
    reg [3:0] pending_req;
    reg [3:0] pending_req_n;

    // Next-state outputs
    reg       door_n;
    reg [1:0] next_floor_n;
    reg       dir_n;

    integer i;
    integer dist;
    integer best_dist;
    reg       found_req;
    reg [1:0] selected_floor;

    // Combinational next-state logic
    always @* begin
        // Default: accumulate incoming requests
        pending_req_n = pending_req | floor_req;

        // Default outputs
        door_n        = 1'b0;
        next_floor_n  = cur_floor;
        dir_n         = dir;

        // If there is a request for the current floor, open door and clear that request
        if (pending_req_n[cur_floor]) begin
            door_n = 1'b1;
            pending_req_n[cur_floor] = 1'b0;
            next_floor_n = cur_floor;
            dir_n = dir;
        end
        else begin
            // Find the nearest requested floor
            found_req      = 1'b0;
            selected_floor = cur_floor;
            best_dist      = 32'h7fffffff;

            for (i = 0; i < 4; i = i + 1) begin
                if (pending_req_n[i]) begin
                    if (i >= cur_floor)
                        dist = i - cur_floor;
                    else
                        dist = cur_floor - i;

                    // Select nearest floor
                    // If distance ties, prefer the lower floor index
                    if ((!found_req) || (dist < best_dist) ||
                        ((dist == best_dist) && (i < selected_floor))) begin
                        found_req      = 1'b1;
                        best_dist      = dist;
                        selected_floor = i[1:0];
                    end
                end
            end

            if (found_req) begin
                next_floor_n = selected_floor;

                if (selected_floor > cur_floor)
                    dir_n = 1'b1;  // up
                else if (selected_floor < cur_floor)
                    dir_n = 1'b0;  // down
                else
                    dir_n = dir;   // no movement needed
            end
            else begin
                // No pending requests
                next_floor_n = cur_floor;
                dir_n = dir;
            end
        end
    end

    // Sequential state/output registers
    always @(posedge clk or posedge rst) begin
        if (rst) begin
            pending_req <= 4'b0000;
            door       <= 1'b0;
            next_floor <= 2'b00;
            dir        <= 1'b1;
        end
        else begin
            pending_req <= pending_req_n;
            door       <= door_n;
            next_floor <= next_floor_n;
            dir        <= dir_n;
        end
    end

endmodule