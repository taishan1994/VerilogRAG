module fan_controller (
    input        clk,
    input        rst,
    input  [7:0] temp,
    input  [7:0] thresh,
    output reg   fan_on,
    output reg [1:0] speed
);

    reg [7:0] diff;

    // Smart fan control
    // speed encoding:
    // 2'b00 : low speed
    // 2'b01 : medium speed
    // 2'b10 : high speed

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            fan_on <= 1'b0;
            speed  <= 2'b00;
            diff   <= 8'b0;
        end else begin
            if (temp > thresh) begin
                diff   <= temp - thresh;
                fan_on <= 1'b1;

                // Set fan speed based on temperature difference
                if ((temp - thresh) >= 8'd8)
                    speed <= 2'b10;   // high speed
                else if ((temp - thresh) >= 8'd4)
                    speed <= 2'b01;   // medium speed
                else
                    speed <= 2'b00;   // low speed
            end else begin
                diff   <= 8'b0;
                fan_on <= 1'b0;
                speed  <= 2'b00;
            end
        end
    end

endmodule