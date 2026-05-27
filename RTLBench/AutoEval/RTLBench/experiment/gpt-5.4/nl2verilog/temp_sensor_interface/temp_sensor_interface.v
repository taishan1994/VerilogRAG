module temp_sensor_interface (
    input        clk,         // System clock
    input        rst,         // Active-high reset
    input        sensor_data, // Serial temperature sensor data input
    output reg [7:0] temp     // 8-bit temperature output (0-255 C)
);

    // Internal shift register to collect serial data
    reg [7:0] shift_reg;

    // Counter to track number of received bits
    reg [2:0] bit_count;

    // Shift in one bit of sensor data on every clock cycle.
    // After 8 bits are received, update the temperature output.
    always @(posedge clk or posedge rst) begin
        if (rst) begin
            shift_reg <= 8'b00000000;
            bit_count <= 3'b000;
            temp      <= 8'b00000000;
        end else begin
            // Shift left and insert new serial bit at LSB
            shift_reg <= {shift_reg[6:0], sensor_data};

            // Count received bits
            if (bit_count == 3'b111) begin
                bit_count <= 3'b000;
                temp      <= {shift_reg[6:0], sensor_data};
            end else begin
                bit_count <= bit_count + 3'b001;
            end
        end
    end

endmodule