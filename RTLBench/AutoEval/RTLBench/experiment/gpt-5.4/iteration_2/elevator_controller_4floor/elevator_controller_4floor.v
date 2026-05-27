module elevator_controller_4floor (
    input            clk,
    input            rst,
    input      [3:0] floor_req,
    input      [1:0] cur_floor,
    output reg       door,
    output reg [1:0] next_floor,
    output reg       dir
);

    // ------------------------------------------------------------------
    // 4-floor elevator controller
    //
    // Floor encoding:
    //   2'b00 : floor 1
    //   2'b01 : floor 2
    //   2'b10 : floor 3
    //   2'b11 : floor 4
    //
    // Request bit mapping:
    //   floor_req[0] : floor 1 request
    //   floor_req[1] : floor 2 request
    //   floor_req[2] : floor 3 request
    //   floor_req[3] : floor 4 request
    //
    // Direction encoding:
    //   dir = 1'b1 : up
    //   dir = 1'b0 : down
    //
    // Operation:
    //   1) Incoming requests are latched internally.
    //   2) If the elevator is at a requested floor, door opens.
    //   3) Otherwise, the controller selects the nearest requested floor.
    //   4) If two requests are equally near, upward direction is preferred.
    //   5) After serving the current floor, that request is cleared.
    // ------------------------------------------------------------------

    reg [3:0] pending_req;
    reg [3:0] effective_req;
    reg [3:0] pending_req_nxt;
    reg       serve_current;

    // ------------------------------------------------------------------
    // Combinational request handling and output generation
    // ------------------------------------------------------------------
    always @* begin
        // Combine stored requests with new incoming requests.
        effective_req   = pending_req | floor_req;
        pending_req_nxt = effective_req;
        serve_current   = 1'b0;

        // Default outputs
        door       = 1'b0;
        next_floor = cur_floor;
        dir        = 1'b1;

        if (rst) begin
            door           = 1'b0;
            next_floor     = 2'b00;
            dir            = 1'b1;
            pending_req_nxt = 4'b0000;
        end else begin
            // Open door if current floor has a pending/new request.
            if (effective_req[cur_floor]) begin
                door         = 1'b1;
                next_floor   = cur_floor;
                serve_current = 1'b1;
                pending_req_nxt[cur_floor] = 1'b0;

                // Deterministic direction while door is open.
                case (cur_floor)
                    2'b00: dir = 1'b1;
                    2'b01: dir = (effective_req[2] || effective_req[3]) ? 1'b1 : 1'b0;
                    2'b10: dir =  effective_req[3] ? 1'b1 : 1'b0;
                    2'b11: dir = 1'b0;
                    default: dir = 1'b1;
                endcase
            end else begin
                // No request at current floor: choose nearest pending request.
                case (cur_floor)
                    2'b00: begin
                        if (effective_req[1]) begin
                            next_floor = 2'b01;
                            dir        = 1'b1;
                        end else if (effective_req[2]) begin
                            next_floor = 2'b10;
                            dir        = 1'b1;
                        end else if (effective_req[3]) begin
                            next_floor = 2'b11;
                            dir        = 1'b1;
                        end
                    end

                    2'b01: begin
                        // Distance 1 tie between floor 1 and floor 3:
                        // prefer upward to floor 3.
                        if (effective_req[2]) begin
                            next_floor = 2'b10;
                            dir        = 1'b1;
                        end else if (effective_req[0]) begin
                            next_floor = 2'b00;
                            dir        = 1'b0;
                        end else if (effective_req[3]) begin
                            next_floor = 2'b11;
                            dir        = 1'b1;
                        end
                    end

                    2'b10: begin
                        // Distance 1 tie between floor 2 and floor 4:
                        // prefer upward to floor 4.
                        if (effective_req[3]) begin
                            next_floor = 2'b11;
                            dir        = 1'b1;
                        end else if (effective_req[1]) begin
                            next_floor = 2'b01;
                            dir        = 1'b0;
                        end else if (effective_req[0]) begin
                            next_floor = 2'b00;
                            dir        = 1'b0;
                        end
                    end

                    2'b11: begin
                        if (effective_req[2]) begin
                            next_floor = 2'b10;
                            dir        = 1'b0;
                        end else if (effective_req[1]) begin
                            next_floor = 2'b01;
                            dir        = 1'b0;
                        end else if (effective_req[0]) begin
                            next_floor = 2'b00;
                            dir        = 1'b0;
                        end
                    end

                    default: begin
                        door       = 1'b0;
                        next_floor = 2'b00;
                        dir        = 1'b1;
                    end
                endcase
            end
        end
    end

    // ------------------------------------------------------------------
    // Sequential storage of pending requests
    // ------------------------------------------------------------------
    always @(posedge clk or posedge rst) begin
        if (rst) begin
            pending_req <= 4'b0000;
        end else begin
            pending_req <= pending_req_nxt;
        end
    end

endmodule