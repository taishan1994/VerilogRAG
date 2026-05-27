module temp_sensor_interface (
    input  wire       clk,
    input  wire       rst,
    input  wire       sensor_data,
    output reg [7:0]  temp
);

    // Shift register to capture 8-bit serial temperature data
    reg [7:0] shift_reg;

    // Counter to track received bits
    reg [2:0] bit_cnt;

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            shift_reg <= 8'd0;
            bit_cnt   <= 3'd0;
            temp      <= 8'd0;
        end else begin
            // Shift in serial data, MSB first
            shift_reg <= {shift_reg[6:0], sensor_data};

            // Count incoming bits and update temperature every 8 bits
            if (bit_cnt == 3'd7) begin
                bit_cnt <= 3'd0;
                temp    <= {shift_reg[6:0], sensor_data};
            end else begin
                bit_cnt <= bit_cnt + 3'd1;
            end
        end
    end

endmodule