module gpio_1bit (
    input  wire clk,   // Clock
    input  wire rst,   // Active-high reset
    input  wire dir,   // Direction control: 1 = output, 0 = input
    input  wire din,   // Data to drive onto io when configured as output
    output reg  dout,  // Registered data sampled from io
    inout  wire io     // Bidirectional GPIO pin
);

    // Drive the IO pin when configured as output; otherwise place it in high-Z.
    assign io = (dir) ? din : 1'bz;

    // Sample the IO pin into dout on each rising edge of the clock.
    // Reset clears the output register.
    always @(posedge clk or posedge rst) begin
        if (rst) begin
            dout <= 1'b0;
        end else begin
            dout <= io;
        end
    end

endmodule