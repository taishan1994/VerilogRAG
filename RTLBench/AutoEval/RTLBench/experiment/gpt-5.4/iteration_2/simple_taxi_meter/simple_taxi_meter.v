module simple_taxi_meter (
    input  wire        clk,
    input  wire        rst,
    input  wire        start,
    input  wire        stop,
    input  wire        dist_pulse,
    output reg [15:0] fare,
    output reg         running
);

    // Counts traveled kilometers while the meter is running.
    reg [15:0] distance_km;

    always @(posedge clk) begin
        if (rst) begin
            // Reset all state
            fare        <= 16'd0;
            running     <= 1'b0;
            distance_km <= 16'd0;
        end else begin
            // Start a new trip only when currently not running
            if (start && !running) begin
                running     <= 1'b1;
                fare        <= 16'd500;   // Base fare covers the first 2 km
                distance_km <= 16'd0;
            end
            // Stop the current trip
            else if (stop && running) begin
                running <= 1'b0;
            end
            // Accumulate distance and fare while running
            else if (running && dist_pulse) begin
                // dist_pulse represents 1 km traveled
                // Extra charge starts after exceeding 2 km
                if (distance_km >= 16'd2) begin
                    fare <= fare + 16'd100;
                end
                distance_km <= distance_km + 16'd1;
            end
        end
    end

endmodule