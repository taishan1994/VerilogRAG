module gpio_1bit (
    input  wire clk,   // Clock
    input  wire rst,   // Active-high reset
    input  wire dir,   // Direction: 1 = drive io with din, 0 = input/Hi-Z
    input  wire din,   // Data to drive on io when dir = 1
    output reg  dout,  // Registered sample of io
    inout  tri  io     // Single-bit bidirectional GPIO pin
);

    // Output-enable is asserted only when reset is deasserted and
    // the GPIO is configured as an output. Any unknown control value
    // forces Hi-Z to avoid driving the pin unexpectedly.
    wire io_oe;
    assign io_oe = ((rst === 1'b0) && (dir === 1'b1)) ? 1'b1 : 1'b0;

    // Tri-state GPIO driver.
    // When io_oe = 1, drive din onto io.
    // When io_oe = 0, release io to high impedance.
    bufif1 gpio_pad_drv (io, din, io_oe);

    // Register the observed GPIO pin value.
    // Reset clears dout to 0.
    always @(posedge clk or posedge rst) begin
        if (rst === 1'b1)
            dout <= 1'b0;
        else
            dout <= io;
    end

endmodule