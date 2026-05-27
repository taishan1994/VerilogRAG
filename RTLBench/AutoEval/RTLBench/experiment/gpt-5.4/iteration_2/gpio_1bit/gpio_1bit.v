module gpio_1bit (
    input  wire clk,   // Clock
    input  wire rst,   // Active-high reset
    input  wire dir,   // Direction control: 1 = output mode, 0 = input mode
    input  wire din,   // Data driven onto io in output mode
    output reg  dout,  // Registered sample of io
    inout  wire io     // Single-bit bidirectional GPIO pin
);

    // Internal output-enable control.
    // Use case-equality so unknown control values do not propagate X onto io:
    //   - rst === 1'b1 : always tri-state the pin
    //   - dir === 1'b1 : drive din when not in reset
    //   - otherwise    : tri-state the pin
    wire io_oe;
    assign io_oe = (rst === 1'b1) ? 1'b0 :
                   (dir === 1'b1) ? 1'b1 :
                                     1'b0;

    // Tri-state GPIO pad driver.
    assign io = io_oe ? din : 1'bz;

    // Register the observed GPIO pin value.
    // Reset clears dout to 0.
    always @(posedge clk or posedge rst) begin
        if (rst) begin
            dout <= 1'b0;
        end else begin
            dout <= io;
        end
    end

endmodule