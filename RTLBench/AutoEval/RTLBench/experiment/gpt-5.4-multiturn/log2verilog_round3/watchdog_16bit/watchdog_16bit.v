// 16-bit watchdog timer
// - Counts clock cycles while enabled
// - Generates a one-clock-cycle timeout pulse when the counter reaches 16'hFFFF
// - Counter resets on reset, when disabled, and after a timeout pulse

module watchdog_16bit (
    input  wire clk,
    input  wire rst,
    input  wire en,
    output reg  timeout
);

    reg [15:0] counter;

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            counter <= 16'd0;
            timeout <= 1'b0;
        end else if (!en) begin
            counter <= 16'd0;
            timeout <= 1'b0;
        end else begin
            if (counter == 16'hFFFF) begin
                counter <= 16'd0;
                timeout <= 1'b1;
            end else begin
                counter <= counter + 16'd1;
                timeout <= 1'b0;
            end
        end
    end

endmodule