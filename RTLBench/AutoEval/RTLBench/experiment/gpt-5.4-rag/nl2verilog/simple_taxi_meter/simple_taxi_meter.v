module simple_taxi_meter (
    input        clk,
    input        rst,
    input        start,
    input        stop,
    input        dist_pulse,
    output reg [15:0] fare,
    output reg        running
);

    // Counts traveled distance in kilometers while meter is running.
    reg [15:0] distance_km;

    always @(posedge clk) begin
        if (rst) begin
            // Synchronous reset
            fare        <= 16'd0;
            running     <= 1'b0;
            distance_km <= 16'd0;
        end else begin
            // Start a new trip
            if (start) begin
                fare        <= 16'd500;  // Base fare for first 2 km
                running     <= 1'b1;
                distance_km <= 16'd0;
            end
            // Stop current trip
            else if (stop) begin
                running <= 1'b0;
            end
            // Process distance pulses only while running
            else if (running && dist_pulse) begin
                // Add 100 cents for each kilometer beyond 2 km
                if (distance_km >= 16'd2) begin
                    fare <= fare + 16'd100;
                end

                distance_km <= distance_km + 16'd1;
            end
        end
    end

endmodule