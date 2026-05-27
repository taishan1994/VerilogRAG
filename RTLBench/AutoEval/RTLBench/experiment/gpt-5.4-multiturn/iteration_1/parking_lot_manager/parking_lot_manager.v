module parking_lot_manager (
    input  wire       clk,
    input  wire       rst,
    input  wire       enter,
    input  wire       exit,
    output reg  [3:0] count,
    output reg        full
);

    // Internal register to track the number of parked vehicles.
    // Range: 0 to 10
    reg [3:0] vehicle_count;

    // Sequential logic for vehicle count update
    always @(posedge clk or posedge rst) begin
        if (rst) begin
            vehicle_count <= 4'd0;
        end else begin
            case ({enter, exit})
                2'b10: begin
                    // Vehicle enters: increment only if parking lot is not full
                    if (vehicle_count < 4'd10)
                        vehicle_count <= vehicle_count + 4'd1;
                    else
                        vehicle_count <= vehicle_count;
                end

                2'b01: begin
                    // Vehicle exits: decrement only if there is at least one vehicle
                    if (vehicle_count > 4'd0)
                        vehicle_count <= vehicle_count - 4'd1;
                    else
                        vehicle_count <= vehicle_count;
                end

                2'b11: begin
                    // Simultaneous enter and exit: no net change
                    vehicle_count <= vehicle_count;
                end

                default: begin
                    // No activity
                    vehicle_count <= vehicle_count;
                end
            endcase
        end
    end

    // Combinational logic for remaining spaces and full flag
    always @(*) begin
        count = 4'd10 - vehicle_count;
        full  = (vehicle_count == 4'd10) ? 1'b1 : 1'b0;
    end

endmodule