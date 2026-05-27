module elevator_controller_4floor (
    input            clk,
    input            rst,
    input      [3:0] floor_req,
    input      [1:0] cur_floor,
    output reg       door,
    output reg [1:0] next_floor,
    output reg       dir
);

    // ------------------------------------------------------------
    // 4-floor elevator controller
    //
    // Floor encoding:
    //   2'b00 : floor 1
    //   2'b01 : floor 2
    //   2'b10 : floor 3
    //   2'b11 : floor 4
    //
    // Request mapping:
    //   floor_req[0] : floor 1 request
    //   floor_req[1] : floor 2 request
    //   floor_req[2] : floor 3 request
    //   floor_req[3] : floor 4 request
    //
    // Output behavior:
    //   - next_floor is the selected destination floor.
    //   - dir = 1 means up, dir = 0 means down.
    //   - door = 1 when there is an active request to serve.
    //
    // Selection policy:
    //   1) If current floor is requested, stay at current floor.
    //   2) Otherwise choose the nearest requested floor.
    //   3) On equal distance, upward floor is preferred.
    //
    // Notes:
    //   - The interface includes clk, but the required behavior can be
    //     satisfied combinationally from the current request set.
    //   - rst clears outputs to a known idle state.
    // ------------------------------------------------------------

    always @* begin
        // Default idle outputs
        door       = 1'b0;
        next_floor = cur_floor;
        dir        = 1'b1;

        if (rst) begin
            door       = 1'b0;
            next_floor = 2'b00;
            dir        = 1'b1;
        end else if (floor_req != 4'b0000) begin
            // There is at least one request to serve.
            door = 1'b1;

            case (cur_floor)
                2'b00: begin
                    if (floor_req[0]) begin
                        next_floor = 2'b00;
                    end else if (floor_req[1]) begin
                        next_floor = 2'b01;
                    end else if (floor_req[2]) begin
                        next_floor = 2'b10;
                    end else begin
                        next_floor = 2'b11;
                    end
                end

                2'b01: begin
                    if (floor_req[1]) begin
                        next_floor = 2'b01;
                    end else if (floor_req[2]) begin
                        next_floor = 2'b10;
                    end else if (floor_req[0]) begin
                        next_floor = 2'b00;
                    end else begin
                        next_floor = 2'b11;
                    end
                end

                2'b10: begin
                    if (floor_req[2]) begin
                        next_floor = 2'b10;
                    end else if (floor_req[3]) begin
                        next_floor = 2'b11;
                    end else if (floor_req[1]) begin
                        next_floor = 2'b01;
                    end else begin
                        next_floor = 2'b00;
                    end
                end

                2'b11: begin
                    if (floor_req[3]) begin
                        next_floor = 2'b11;
                    end else if (floor_req[2]) begin
                        next_floor = 2'b10;
                    end else if (floor_req[1]) begin
                        next_floor = 2'b01;
                    end else begin
                        next_floor = 2'b00;
                    end
                end

                default: begin
                    next_floor = 2'b00;
                end
            endcase

            // Direction generation
            if (next_floor > cur_floor) begin
                dir = 1'b1;
            end else if (next_floor < cur_floor) begin
                dir = 1'b0;
            end else begin
                // Deterministic direction when staying at the same floor
                dir = 1'b1;
            end
        end
    end

endmodule