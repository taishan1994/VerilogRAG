module fan_controller (
    input  wire       clk,
    input  wire       rst,
    input  wire [7:0] temp,
    input  wire [7:0] thresh,
    output reg        fan_on,
    output reg  [1:0] speed
);

    reg [7:0] temp_diff;

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            fan_on    <= 1'b0;
            speed     <= 2'b00;
            temp_diff <= 8'b0;
        end else begin
            if (temp > thresh) begin
                fan_on    <= 1'b1;
                temp_diff <= temp - thresh;

                // Speed selection based on temperature difference:
                // 00 : low speed    (difference = 1 to 10)
                // 01 : medium speed (difference = 11 to 20)
                // 10 : high speed   (difference > 20)
                if ((temp - thresh) <= 8'd10)
                    speed <= 2'b00;
                else if ((temp - thresh) <= 8'd20)
                    speed <= 2'b01;
                else
                    speed <= 2'b10;
            end else begin
                fan_on    <= 1'b0;
                speed     <= 2'b00;
                temp_diff <= 8'b0;
            end
        end
    end

endmodule