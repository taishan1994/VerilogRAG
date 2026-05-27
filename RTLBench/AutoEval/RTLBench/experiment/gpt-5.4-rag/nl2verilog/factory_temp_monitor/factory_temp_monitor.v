module factory_temp_monitor (
    input         clk,
    input         rst,
    input  [7:0]  temp,
    output reg    alarm,
    output reg [7:0] temp_out
);

    // Factory temperature monitoring system
    // - temp_out stores the latest temperature reading
    // - alarm is asserted when temperature exceeds 80 degrees C

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            temp_out <= 8'd0;
            alarm    <= 1'b0;
        end else begin
            temp_out <= temp;

            if (temp > 8'd80)
                alarm <= 1'b1;
            else
                alarm <= 1'b0;
        end
    end

endmodule