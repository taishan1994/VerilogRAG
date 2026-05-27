module simple_taxi_meter (
    input  wire        clk,
    input  wire        rst,
    input  wire        start,
    input  wire        stop,
    input  wire        dist_pulse,
    output reg [15:0]  fare,
    output reg         running
);

    // Counts traveled kilometers while the meter is running.
    // 0 -> no kilometer pulse received yet
    // 1 -> 1 km traveled
    // 2 -> 2 km traveled
    // 3+ -> fare increases by 100 cents for each additional km
    reg [15:0] distance_km;

    always @(posedge clk) begin
        if (rst) begin
            fare        <= 16'd0;
            running     <= 1'b0;
            distance_km <= 16'd0;
        end else begin
            // Start has priority over stop and distance processing.
            if (start) begin
                fare        <= 16'd500;
                running     <= 1'b1;
                distance_km <= 16'd0;
            end else if (stop) begin
                running     <= 1'b0;
            end else if (running && dist_pulse) begin
                distance_km <= distance_km + 16'd1;

                // Base fare covers the first 2 km.
                // Starting from the 3rd kilometer pulse, add 100 cents per km.
                if (distance_km >= 16'd2) begin
                    fare <= fare + 16'd100;
                end
            end
        end
    end

endmodule