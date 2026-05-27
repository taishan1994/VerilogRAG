module elevator_controller_4floor (
    input            clk,
    input            rst,
    input      [3:0] floor_req,
    input      [1:0] cur_floor,
    output reg       door,
    output reg [1:0] next_floor,
    output reg       dir
);

    // Stores latched requests that have not been serviced yet.
    reg [3:0] pending_req;

    // Next value for pending requests.
    reg [3:0] pending_req_n;

    // Temporary combinational variables.
    reg [3:0] active_req;
    reg [3:0] search_req;
    reg       found_req;
    reg [1:0] selected_floor;
    integer   i;
    integer   dist;
    integer   best_dist;

    //--------------------------------------------------------------------------
    // Combinational control logic
    //
    // Behavior:
    // 1. New requests are merged with pending requests.
    // 2. If the current floor is requested, open the door and clear that request.
    // 3. next_floor points to the next remaining requested floor, if any.
    // 4. If no request remains, next_floor stays at cur_floor.
    //--------------------------------------------------------------------------
    always @* begin
        // Merge newly arrived requests with stored pending requests.
        active_req   = pending_req | floor_req;
        pending_req_n = active_req;

        // Default outputs.
        door        = 1'b0;
        next_floor  = cur_floor;
        dir         = 1'b1;   // Default direction when idle.

        // If current floor is requested, service it immediately.
        if (active_req[cur_floor]) begin
            door = 1'b1;
            pending_req_n[cur_floor] = 1'b0;
        end

        // Search remaining requests after servicing current floor, if any.
        search_req     = pending_req_n;
        found_req      = 1'b0;
        selected_floor = cur_floor;
        best_dist      = 32'h7fffffff;

        for (i = 0; i < 4; i = i + 1) begin
            if (search_req[i]) begin
                if (i >= cur_floor)
                    dist = i - cur_floor;
                else
                    dist = cur_floor - i;

                // Choose nearest floor.
                // If tied, choose the lower floor index.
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
            dir = 1'b1;   // up
        else if (next_floor < cur_floor)
            dir = 1'b0;   // down
        else
            dir = 1'b1;   // no movement needed; keep a defined value
    end

    //--------------------------------------------------------------------------
    // Sequential request storage
    //--------------------------------------------------------------------------
    always @(posedge clk or posedge rst) begin
        if (rst)
            pending_req <= 4'b0000;
        else
            pending_req <= pending_req_n;
    end

endmodule