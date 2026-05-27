module fan_controller (
    input        clk,
    input        rst,
    input  [7:0] temp,
    input  [7:0] thresh,
    output reg   fan_on,
    output reg [1:0] speed
);

    // Difference between current temperature and threshold
    reg [7:0] diff;

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            fan_on <= 1'b0;
            speed  <= 2'b00;
            diff   <= 8'b0;
        end else begin
            if (temp > thresh) begin
                diff   <= temp - thresh;
                fan_on <= 1'b1;

                // Speed selection based on temperature difference:
                // 00 = low speed    : diff = 1 to 3
                // 01 = medium speed : diff = 4 to 7
                // 10 = high speed   : diff >= 8
                if ((temp - thresh) >= 8'd8)
                    speed <= 2'b10;
                else if ((temp - thresh) >= 8'd4)
                    speed <= 2'b01;
                else
                    speed <= 2'b00;
            end else begin
                diff   <= 8'b0;
                fan_on <= 1'b0;
                speed  <= 2'b00;
            end
        end
    end

endmodule