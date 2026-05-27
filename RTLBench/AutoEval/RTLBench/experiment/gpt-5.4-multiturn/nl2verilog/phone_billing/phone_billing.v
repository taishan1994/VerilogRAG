module phone_billing (
    input  wire        clk,
    input  wire        rst,
    input  wire        start,
    input  wire        stop,
    output reg [15:0]  cost,
    output reg         active
);

    // Assumption:
    // - clk is a 1 Hz clock, so 60 clock cycles correspond to 60 seconds.
    // - Billing starts immediately on start with an initial charge of 30 cents.
    // - While active, cost increases by 30 cents every 60 seconds.
    // - Any partial minute is already covered by the initial 30-cent charge.

    reg [5:0] sec_count;  // Counts 0 to 59 seconds

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            cost      <= 16'd0;
            active    <= 1'b0;
            sec_count <= 6'd0;
        end else begin
            if (active) begin
                if (stop) begin
                    // Stop billing, preserve accumulated cost
                    active    <= 1'b0;
                    sec_count <= 6'd0;
                    cost      <= cost;
                end else begin
                    // Continue billing while call is active
                    if (sec_count == 6'd59) begin
                        sec_count <= 6'd0;
                        cost      <= cost + 16'd30;
                    end else begin
                        sec_count <= sec_count + 6'd1;
                        cost      <= cost;
                    end
                    active <= 1'b1;
                end
            end else begin
                if (start) begin
                    // Start a new call and charge the first-minute fee immediately
                    active    <= 1'b1;
                    cost      <= 16'd30;
                    sec_count <= 6'd0;
                end else begin
                    active    <= 1'b0;
                    cost      <= cost;
                    sec_count <= 6'd0;
                end
            end
        end
    end

endmodule