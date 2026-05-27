module gpio_1bit (
    input  wire clk,   // Clock
    input  wire rst,   // Active-high reset
    input  wire dir,   // Direction control: 1 = output mode, 0 = input mode
    input  wire din,   // Data driven onto io in output mode
    output reg  dout,  // Registered sample of io
    inout  wire io     // Single-bit bidirectional GPIO pin
);

    // Drive the GPIO pin only when:
    // 1) reset is inactive, and
    // 2) the pin is configured as an output.
    // During reset, force the pin to high-impedance.
    assign io = (!rst && dir) ? din : 1'bz;

    // Register the observed pin value.
    // Reset clears dout to 0.
    always @(posedge clk or posedge rst) begin
        if (rst) begin
            dout <= 1'b0;
        end else begin
            dout <= io;
        end
    end

endmodule