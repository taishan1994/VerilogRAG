module simple_taxi_meter (
    input  wire        clk,
    input  wire        rst,
    input  wire        start,
    input  wire        stop,
    input  wire        dist_pulse,
    output reg [15:0]  fare,
    output reg         running
);

    // Counts traveled kilometers for the current trip.
    reg [15:0] distance_count;

    always @(posedge clk) begin
        if (rst) begin
            // Synchronous reset
            fare           <= 16'd0;
            running        <= 1'b0;
            distance_count <= 16'd0;
        end else if (start) begin
            // Start a new trip
            fare           <= 16'd500; // Base fare for up to 2 km
            running        <= 1'b1;
            distance_count <= 16'd0;
        end else if (stop) begin
            // Stop the current trip
            running        <= 1'b0;
            distance_count <= distance_count;
            fare           <= fare;
        end else if (running && dist_pulse) begin
            // Each dist_pulse represents 1 km
            // Additional fare starts after 2 km, i.e. from the 3rd km onward
            if (distance_count >= 16'd2)
                fare <= fare + 16'd100;

            distance_count <= distance_count + 16'd1;
            running        <= running;
        end else begin
            // Hold state
            fare           <= fare;
            running        <= running;
            distance_count <= distance_count;
        end
    end

endmodule