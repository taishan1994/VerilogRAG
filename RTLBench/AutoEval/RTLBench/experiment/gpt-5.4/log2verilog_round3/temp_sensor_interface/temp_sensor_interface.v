module temp_sensor_interface (
    input        clk,         // System clock
    input        rst,         // Active-high asynchronous reset
    input        sensor_data, // Serial temperature sensor data input
    output reg [7:0] temp     // 8-bit temperature output (0-255 C)
);

    // Shift register used to collect 8 serial bits from the sensor.
    // The incoming serial stream is assumed to be MSB-first, so the new
    // bit is shifted into bit[7] and existing bits move toward bit[0].
    reg [7:0] shift_reg;

    // Counts how many bits have been received in the current byte.
    reg [2:0] bit_count;

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            shift_reg <= 8'b00000000;
            bit_count <= 3'b000;
            temp      <= 8'b00000000;
        end else begin
            // Shift in the new serial bit.
            shift_reg <= {sensor_data, shift_reg[7:1]};

            // After 8 received bits, latch the completed temperature byte.
            if (bit_count == 3'b111) begin
                bit_count <= 3'b000;
                temp      <= {sensor_data, shift_reg[7:1]};
            end else begin
                bit_count <= bit_count + 3'b001;
            end
        end
    end

endmodule