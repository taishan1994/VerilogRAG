module temp_sensor_interface (
    input        clk,
    input        rst,
    input        sensor_data,
    output reg [7:0] temp
);

    // Internal shift register to collect 8 serial bits
    reg [7:0] shift_reg;
    reg [2:0] bit_count;

    // Shift in serial sensor data and update temperature every 8 bits
    always @(posedge clk or posedge rst) begin
        if (rst) begin
            shift_reg <= 8'b00000000;
            bit_count <= 3'b000;
            temp      <= 8'b00000000;
        end else begin
            // Shift left and capture new serial bit at LSB
            shift_reg <= {shift_reg[6:0], sensor_data};

            if (bit_count == 3'd7) begin
                // Complete 8-bit temperature word received
                temp      <= {shift_reg[6:0], sensor_data};
                bit_count <= 3'b000;
            end else begin
                bit_count <= bit_count + 3'd1;
            end
        end
    end

endmodule