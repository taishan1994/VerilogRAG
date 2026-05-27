module factory_temp_monitor (
    input  wire       clk,
    input  wire       rst,
    input  wire [7:0] temp,
    output reg        alarm,
    output reg  [7:0] temp_out
);

    // Temperature threshold for alarm trigger: 80°C
    localparam [7:0] TEMP_THRESHOLD = 8'd80;

    // Sequential logic:
    // - On reset, clear alarm and temperature output
    // - Otherwise, capture latest temperature and update alarm status
    always @(posedge clk or posedge rst) begin
        if (rst) begin
            temp_out <= 8'd0;
            alarm    <= 1'b0;
        end else begin
            temp_out <= temp;
            if (temp > TEMP_THRESHOLD)
                alarm <= 1'b1;
            else
                alarm <= 1'b0;
        end
    end

endmodule