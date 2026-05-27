module parking_lot_manager (
    input  wire       clk,
    input  wire       rst,
    input  wire       enter,
    input  wire       exit,
    output reg  [3:0] count,
    output reg        full
);

    // Internal register to track occupied parking spaces.
    // Range: 0 to 10
    reg [3:0] occupied;

    // Sequential logic for occupancy tracking
    always @(posedge clk or posedge rst) begin
        if (rst) begin
            occupied <= 4'd0;
        end else begin
            case ({enter, exit})
                2'b10: begin
                    // Vehicle enters: increment occupied count if not full
                    if (occupied < 4'd10)
                        occupied <= occupied + 4'd1;
                    else
                        occupied <= occupied;
                end

                2'b01: begin
                    // Vehicle exits: decrement occupied count if not empty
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

    // Combinational logic for remaining space count and full flag
    always @(*) begin
        count = 4'd10 - occupied;
        full  = (occupied == 4'd10) ? 1'b1 : 1'b0;
    end

endmodule