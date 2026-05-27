// Single-bit GPIO module
// dir = 1: drive io with din
// dir = 0: io is high-impedance and external value is sampled to dout
// rst = 1: io is forced to high-impedance and dout is cleared to 0

module gpio_1bit (
    input  wire clk,   // Clock input
    input  wire rst,   // Active-high reset
    input  wire dir,   // Direction control: 1 = output, 0 = input
    input  wire din,   // Data to drive on io when configured as output
    output reg  dout,  // Registered data sampled from io
    inout  wire io     // Bidirectional GPIO pin
);

    // Drive the GPIO pin only when not in reset and configured as output.
    // During reset, the pin must be high-impedance.
    assign io = (!rst && dir) ? din : 1'bz;

    // Sample the GPIO pin into dout.
    // On reset, clear dout to 0.
    always @(posedge clk or posedge rst) begin
        if (rst)
            dout <= 1'b0;
        else
            dout <= io;
    end

endmodule