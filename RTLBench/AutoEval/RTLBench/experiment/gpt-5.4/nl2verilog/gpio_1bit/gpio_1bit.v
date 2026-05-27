module gpio_1bit (
    input  wire clk,   // Clock
    input  wire rst,   // Active-high reset
    input  wire dir,   // Direction control: 1 = drive output, 0 = input mode
    input  wire din,   // Data to drive onto io when dir = 1
    output reg  dout,  // Registered data sampled from io
    inout  wire io     // Bidirectional GPIO pin
);

    // Drive the bidirectional pin only when configured as output.
    // Otherwise, place the pin in high-impedance state.
    assign io = (dir == 1'b1) ? din : 1'bz;

    // Sample the GPIO pin on the rising edge of the clock.
    // Clear the output register during reset.
    always @(posedge clk or posedge rst) begin
        if (rst) begin
            dout <= 1'b0;
        end else begin
            dout <= io;
        end
    end

endmodule