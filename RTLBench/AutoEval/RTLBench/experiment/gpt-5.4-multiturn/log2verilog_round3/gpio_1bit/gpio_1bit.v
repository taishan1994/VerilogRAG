// Single-bit GPIO module
// dir = 1: drive io with din
// dir = 0: io is high-impedance and external value on io is sampled into dout
// rst = 1: io is forced to high-impedance and dout is cleared to 0

module gpio_1bit (
    input  wire clk,   // Clock input
    input  wire rst,   // Active-high reset
    input  wire dir,   // Direction control: 1 = output, 0 = input
    input  wire din,   // Data to drive on io when configured as output
    output reg  dout,  // Registered data sampled from io
    inout        io    // Bidirectional GPIO pin
);

    // Output-enable for the GPIO driver.
    // Reset has highest priority and always disables driving the pin.
    wire drive_en;
    assign drive_en = (~rst) & dir;

    // Tri-state output buffer for the GPIO pin.
    // When drive_en is 1, io is driven with din.
    // When drive_en is 0, io is high-impedance.
    bufif1 gpio_buf (io, din, drive_en);

    // Sample the pin value on each rising clock edge when not in reset.
    // During reset, clear dout to 0.
    always @(posedge clk or posedge rst) begin
        if (rst)
            dout <= 1'b0;
        else
            dout <= io;
    end

endmodule