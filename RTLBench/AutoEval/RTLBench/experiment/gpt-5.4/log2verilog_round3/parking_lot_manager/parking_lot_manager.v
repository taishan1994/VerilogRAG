module parking_lot_manager (
    input  wire       clk,
    input  wire       rst,
    input  wire       enter,
    input  wire       exit,
    output reg  [3:0] count,
    output reg        full
);

    // Parking lot capacity = 10 vehicles
    // Internal register stores the number of occupied spaces.
    reg [3:0] occupied;

    always @(posedge clk) begin
        if (rst) begin
            occupied <= 4'd0;
            count    <= 4'd10;
            full     <= 1'b0;
        end else begin
            // Vehicle count update
            case ({enter, exit})
                2'b10: begin
                    // Enter only: increment occupied count if lot is not full
                    if (occupied < 4'd10)
                        occupied <= occupied + 4'd1;
                    else
                        occupied <= occupied;
                end

                2'b01: begin
                    // Exit only: decrement occupied count if lot is not empty
                    if (occupied > 4'd0)
                        occupied <= occupied - 4'd1;
                    else
                        occupied <= occupied;
                end

                2'b11: begin
                    // Simultaneous enter and exit: no net change
                    occupied <= occupied;
                end

                default: begin
                    // No activity
                    occupied <= occupied;
                end
            endcase

            // Update outputs based on next occupied value
            case ({enter, exit})
                2'b10: begin
                    if (occupied < 4'd10) begin
                        count <= 4'd10 - (occupied + 4'd1);
                        full  <= ((occupied + 4'd1) == 4'd10) ? 1'b1 : 1'b0;
                    end else begin
                        count <= 4'd0;
                        full  <= 1'b1;
                    end
                end

                2'b01: begin
                    if (occupied > 4'd0) begin
                        count <= 4'd10 - (occupied - 4'd1);
                        full  <= 1'b0;
                    end else begin
                        count <= 4'd10;
                        full  <= 1'b0;
                    end
                end

                2'b11: begin
                    count <= 4'd10 - occupied;
                    full  <= (occupied == 4'd10);
                end

                default: begin
                    count <= 4'd10 - occupied;
                    full  <= (occupied == 4'd10);
                end
            endcase
        end
    end

endmodule