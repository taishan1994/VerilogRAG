module parking_lot_manager (
    input  wire       clk,
    input  wire       rst,
    input  wire       enter,
    input  wire       exit,
    output reg  [3:0] count,
    output reg        full
);

    // Parking lot capacity = 10 vehicles
    parameter [3:0] CAPACITY = 4'd10;

    // Internal register to track occupied spaces
    reg [3:0] occupied;

    // Sequential logic for occupancy tracking
    always @(posedge clk) begin
        if (rst) begin
            occupied <= 4'd0;
        end else begin
            case ({enter, exit})
                2'b10: begin
                    // Vehicle enters only if parking lot is not full
                    if (occupied < CAPACITY)
                        occupied <= occupied + 4'd1;
                    else
                        occupied <= occupied;
                end

                2'b01: begin
                    // Vehicle exits only if at least one vehicle is parked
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
        end
    end

    // Combinational outputs
    always @(*) begin
        count = CAPACITY - occupied;
        full  = (occupied == CAPACITY) ? 1'b1 : 1'b0;
    end

endmodule