module elevator_controller_4floor (
    input            clk,
    input            rst,
    input      [3:0] floor_req,
    input      [1:0] cur_floor,
    output reg       door,
    output reg [1:0] next_floor,
    output reg       dir
);

    // ---------------------------------------------------------------------
    // 4-floor elevator controller
    //
    // floor encoding:
    //   2'b00 -> floor 1
    //   2'b01 -> floor 2
    //   2'b10 -> floor 3
    //   2'b11 -> floor 4
    //
    // dir encoding:
    //   1'b1 -> up
    //   1'b0 -> down
    //
    // Behavior:
    //   1) If the current floor has a request, open the door.
    //   2) Otherwise choose the nearest requested floor.
    //   3) If two requests are equally near, prefer upward movement.
    //   4) If no request exists, stay at current floor with door closed.
    //
    // Note:
    //   Outputs are generated combinationally from the current inputs so
    //   they reflect requests immediately during simulation.
    // ---------------------------------------------------------------------

    // clk is kept in the interface per requirement.
    // This implementation does not require internal sequential state.

    always @* begin
        // Safe defaults
        door      = 1'b0;
        next_floor = cur_floor;
        dir       = 1'b1;

        if (rst) begin
            door      = 1'b0;
            next_floor = 2'b00;
            dir       = 1'b1;
        end else begin
            case (cur_floor)
                2'b00: begin
                    // Current floor = floor 1
                    if (floor_req[0]) begin
                        door      = 1'b1;
                        next_floor = 2'b00;
                        dir       = 1'b1;
                    end else if (floor_req[1]) begin
                        next_floor = 2'b01;
                        dir       = 1'b1;
                    end else if (floor_req[2]) begin
                        next_floor = 2'b10;
                        dir       = 1'b1;
                    end else if (floor_req[3]) begin
                        next_floor = 2'b11;
                        dir       = 1'b1;
                    end
                end

                2'b01: begin
                    // Current floor = floor 2
                    if (floor_req[1]) begin
                        door      = 1'b1;
                        next_floor = 2'b01;
                        // If serving current floor, keep a deterministic direction.
                        // Prefer up when there are pending requests above, else down.
                        if (floor_req[2] || floor_req[3])
                            dir = 1'b1;
                        else
                            dir = 1'b0;
                    end else if (floor_req[2]) begin
                        // Distance 1 upward
                        next_floor = 2'b10;
                        dir       = 1'b1;
                    end else if (floor_req[0]) begin
                        // Distance 1 downward
                        next_floor = 2'b00;
                        dir       = 1'b0;
                    end else if (floor_req[3]) begin
                        // Distance 2 upward
                        next_floor = 2'b11;
                        dir       = 1'b1;
                    end
                end

                2'b10: begin
                    // Current floor = floor 3
                    if (floor_req[2]) begin
                        door      = 1'b1;
                        next_floor = 2'b10;
                        // Prefer up when there are pending requests above, else down.
                        if (floor_req[3])
                            dir = 1'b1;
                        else
                            dir = 1'b0;
                    end else if (floor_req[3]) begin
                        // Distance 1 upward
                        next_floor = 2'b11;
                        dir       = 1'b1;
                    end else if (floor_req[1]) begin
                        // Distance 1 downward
                        next_floor = 2'b01;
                        dir       = 1'b0;
                    end else if (floor_req[0]) begin
                        // Distance 2 downward
                        next_floor = 2'b00;
                        dir       = 1'b0;
                    end
                end

                2'b11: begin
                    // Current floor = floor 4
                    if (floor_req[3]) begin
                        door      = 1'b1;
                        next_floor = 2'b11;
                        dir       = 1'b0;
                    end else if (floor_req[2]) begin
                        next_floor = 2'b10;
                        dir       = 1'b0;
                    end else if (floor_req[1]) begin
                        next_floor = 2'b01;
                        dir       = 1'b0;
                    end else if (floor_req[0]) begin
                        next_floor = 2'b00;
                        dir       = 1'b0;
                    end
                end

                default: begin
                    door      = 1'b0;
                    next_floor = 2'b00;
                    dir       = 1'b1;
                end
            endcase
        end
    end

endmodule