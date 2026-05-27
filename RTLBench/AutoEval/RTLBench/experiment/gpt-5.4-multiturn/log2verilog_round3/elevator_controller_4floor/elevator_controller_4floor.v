module elevator_controller_4floor (
    input            clk,
    input            rst,
    input      [3:0] floor_req,
    input      [1:0] cur_floor,
    output reg       door,
    output reg [1:0] next_floor,
    output reg       dir
);

    // Internal variables for nearest-floor search.
    integer i;
    integer dist;
    integer best_dist;
    reg     found_req;
    reg [1:0] selected_floor;

    //--------------------------------------------------------------------------
    // Combinational elevator request selection
    //
    // floor_req bit mapping:
    //   floor_req[0] -> floor code 2'b00
    //   floor_req[1] -> floor code 2'b01
    //   floor_req[2] -> floor code 2'b10
    //   floor_req[3] -> floor code 2'b11
    //
    // Behavior:
    //   1. If there is at least one request, choose a target floor.
    //   2. The chosen target is the nearest requested floor to cur_floor.
    //   3. If two requested floors are equally near, either is acceptable;
    //      this implementation keeps the first one found in the search.
    //   4. door is asserted whenever there is an active request.
    //   5. If there is no request, remain at the current floor with door=0.
    //--------------------------------------------------------------------------
    always @* begin
        // Default outputs.
        door          = 1'b0;
        next_floor    = cur_floor;
        dir           = 1'b1;
        found_req     = 1'b0;
        selected_floor = cur_floor;
        best_dist     = 32'h7fffffff;

        // Search all requested floors and choose the nearest one.
        for (i = 0; i < 4; i = i + 1) begin
            if (floor_req[i]) begin
                if (i >= cur_floor)
                    dist = i - cur_floor;
                else
                    dist = cur_floor - i;

                if ((!found_req) || (dist < best_dist)) begin
                    found_req      = 1'b1;
                    best_dist      = dist;
                    selected_floor = i[1:0];
                end
            end
        end

        if (found_req) begin
            door       = 1'b1;
            next_floor = selected_floor;

            if (selected_floor > cur_floor)
                dir = 1'b1;
            else if (selected_floor < cur_floor)
                dir = 1'b0;
            else
                dir = 1'b1;
        end
        else begin
            door       = 1'b0;
            next_floor = cur_floor;
            dir        = 1'b1;
        end
    end

    // clk and rst are part of the required interface.
    // This controller is implemented as pure combinational decision logic.

endmodule