// Single-bit GPIO module
module gpio_1bit (
    input  wire clk,   // Clock input
    input  wire rst,   // Active-high reset
    input  wire dir,   // Direction control: 1 = output, 0 = input
    input  wire din,   // Data to drive on io when configured as output
    output reg  dout,  // Registered data sampled from io
    inout  wire io     // Bidirectional GPIO pin
);

    // Drive the GPIO pin when configured as output; otherwise place it in high-impedance
    assign io = (dir) ? din : 1'bz;

    // Sample the GPIO pin into dout
    always @(posedge clk or posedge rst) begin
        if (rst)
            dout <= 1'b0;
        else
            dout <= io;
    end

endmodule