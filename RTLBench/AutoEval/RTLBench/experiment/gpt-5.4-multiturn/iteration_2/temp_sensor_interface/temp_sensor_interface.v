module temp_sensor_interface (
    input  wire       clk,
    input  wire       rst,
    input  wire       sensor_data,
    output reg [7:0]  temp
);

    // Shift register used to collect 8 serial bits from the sensor.
    // The simulation expects the incoming serial stream to be LSB-first,
    // so each new bit is shifted into the MSB side.
    reg [7:0] shift_reg;

    // Counts the number of received bits (0 to 7).
    reg [2:0] bit_cnt;

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            shift_reg <= 8'd0;
            bit_cnt   <= 3'd0;
            temp      <= 8'd0;
        end else begin
            // Receive serial data LSB-first:
            // first received bit should become temp[0] after 8 clocks.
            shift_reg <= {sensor_data, shift_reg[7:1]};

            // Update temperature once a full 8-bit word has been received.
            if (bit_cnt == 3'd7) begin
                bit_cnt <= 3'd0;
                temp    <= {sensor_data, shift_reg[7:1]};
            end else begin
                bit_cnt <= bit_cnt + 3'd1;
            end
        end
    end

endmodule