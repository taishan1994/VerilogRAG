// Single-bit GPIO module
module gpio_1bit (
    input  wire clk,   // Clock
    input  wire rst,   // Active-high reset
    input  wire dir,   // Direction control: 1 = output, 0 = input
    input  wire din,   // Data to drive on io when configured as output
    output reg  dout,  // Sampled data from io
    inout  wire io     // Bidirectional GPIO pin
);

    // Tri-state output driver:
    // When dir = 1, drive io with din.
    // When dir = 0, place io in high-impedance state for input mode.
    assign io = (dir) ? din : 1'bz;

    // Sample the io pin on the rising edge of the clock.
    // Clear dout on reset.
    always @(posedge clk or posedge rst) begin
        if (rst) begin
            dout <= 1'b0;
        end else begin
            dout <= io;
        end
    end

endmodule