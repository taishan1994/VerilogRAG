module fan_controller (
    input  wire       clk,
    input  wire       rst,
    input  wire [7:0] temp,
    input  wire [7:0] thresh,
    output reg        fan_on,
    output reg  [1:0] speed
);

    reg [7:0] diff;

    // Smart fan control:
    // - fan_on = 1 when temp > thresh
    // - speed based on (temp - thresh):
    //     2'b00 : low speed    (difference = 1 to 10)
    //     2'b01 : medium speed (difference = 11 to 20)
    //     2'b10 : high speed   (difference > 20)
    // - when rst = 1, fan is turned off

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            fan_on <= 1'b0;
            speed  <= 2'b00;
            diff   <= 8'd0;
        end else begin
            if (temp > thresh) begin
                diff   <= temp - thresh;
                fan_on <= 1'b1;

                if ((temp - thresh) <= 8'd10)
                    speed <= 2'b00;
                else if ((temp - thresh) <= 8'd20)
                    speed <= 2'b01;
                else
                    speed <= 2'b10;
            end else begin
                diff   <= 8'd0;
                fan_on <= 1'b0;
                speed  <= 2'b00;
            end
        end
    end

endmodule