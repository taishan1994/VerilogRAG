module elevator_controller_4floor (
    input            clk,
    input            rst,
    input      [3:0] floor_req,
    input      [1:0] cur_floor,
    output reg       door,
    output reg [1:0] next_floor,
    output reg       dir
);

    // Latched requests that are waiting to be serviced.
    reg [3:0] pending_req;
    reg [3:0] pending_req_n;

    // Combinational search variables.
    reg [3:0] active_req;
    reg [3:0] cur_floor_mask;
    reg       cur_floor_hit;
    reg       found_req;
    reg [1:0] selected_floor;
    integer   i;
    integer   dist;
    integer   best_dist;

    //--------------------------------------------------------------------------
    // Combinational controller
    //
    // floor_req bit mapping:
    //   floor_req[0] -> floor 0 (2'b00)
    //   floor_req[1] -> floor 1 (2'b01)
    //   floor_req[2] -> floor 2 (2'b10)
    //   floor_req[3] -> floor 3 (2'b11)
    //
    // Behavior:
    // 1. Latch and remember requests until they are serviced.
    // 2. If the current floor is requested, open the door and keep next_floor
    //    at the current floor for this cycle.
    // 3. Otherwise, choose the nearest pending/requested floor.
    // 4. If no request exists, stay at the current floor.
    //--------------------------------------------------------------------------
    always @* begin
        // Merge new requests with stored requests.
        active_req    = pending_req | floor_req;
        pending_req_n = active_req;

        // Defaults.
        door          = 1'b0;
        next_floor    = cur_floor;
        dir           = 1'b1;
        cur_floor_mask = 4'b0000;
        cur_floor_hit  = 1'b0;

        // Decode current floor to a one-hot mask.
        case (cur_floor)
            2'b00: cur_floor_mask = 4'b0001;
            2'b01: cur_floor_mask = 4'b0010;
            2'b10: cur_floor_mask = 4'b0100;
            2'b11: cur_floor_mask = 4'b1000;
            default: cur_floor_mask = 4'b0000;
        endcase

        cur_floor_hit = |(active_req & cur_floor_mask);

        // Service current floor immediately.
        if (cur_floor_hit) begin
            door          = 1'b1;
            next_floor    = cur_floor;
            pending_req_n = active_req & ~cur_floor_mask;
            dir           = 1'b1;
        end
        else begin
            // Search for the nearest requested floor.
            found_req      = 1'b0;
            selected_floor = cur_floor;
            best_dist      = 32'h7fffffff;

            for (i = 0; i < 4; i = i + 1) begin
                if (active_req[i]) begin
                    if (i >= cur_floor)
                        dist = i - cur_floor;
                    else
                        dist = cur_floor - i;

                    // Choose nearest floor; if tied, choose lower index.
                    if ((!found_req) ||
                        (dist < best_dist) ||
                        ((dist == best_dist) && (i < selected_floor))) begin
                        found_req      = 1'b1;
                        best_dist      = dist;
                        selected_floor = i[1:0];
                    end
                end
            end

            if (found_req)
                next_floor = selected_floor;
            else
                next_floor = cur_floor;

            if (next_floor > cur_floor)
                dir = 1'b1;
            else if (next_floor < cur_floor)
                dir = 1'b0;
            else
                dir = 1'b1;
        end
    end

    //--------------------------------------------------------------------------
    // Sequential storage for pending requests
    //--------------------------------------------------------------------------
    always @(posedge clk or posedge rst) begin
        if (rst)
            pending_req <= 4'b0000;
        else
            pending_req <= pending_req_n;
    end

endmodule