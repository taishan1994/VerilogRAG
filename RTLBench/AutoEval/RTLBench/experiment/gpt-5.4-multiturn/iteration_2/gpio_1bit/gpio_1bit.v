// Single-bit GPIO module
// dir = 1: drive io with din
// dir = 0: io is high-impedance and external value is sampled into dout
// rst = 1: io is forced to high-impedance and dout is cleared to 0

module gpio_1bit (
    input  wire clk,   // Clock input
    input  wire rst,   // Active-high reset
    input  wire dir,   // Direction control: 1 = output, 0 = input
    input  wire din,   // Data to drive on io when configured as output
    output reg  dout,  // Registered data sampled from io
    inout  wire io     // Bidirectional GPIO pin
);

    // Tri-state drive control for the GPIO pin.
    // Use explicit 1'b0/1'b1 comparisons so that unknown control values
    // do not propagate X onto io; any non-output condition leaves io in Z.
    assign io = ((rst == 1'b0) && (dir == 1'b1)) ? din : 1'bz;

    // Sample io only when configured as input.
    // Clear dout during reset.
    always @(posedge clk or posedge rst) begin
        if (rst == 1'b1)
            dout <= 1'b0;
        else if (dir == 1'b0)
            dout <= io;
        else
            dout <= dout;
    end

endmodule