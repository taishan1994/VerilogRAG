// 8-bit GPIO module
// dir[i] = 1: drive io[i] with din[i]
// dir[i] = 0: set io[i] to high-impedance and sample io[i] into dout[i]
//
// Notes:
// - GPIO outputs are driven directly from din so pin values update immediately.
// - dout is registered on the rising edge of clk.
// - During reset, all GPIO pins are forced to high-impedance and dout is cleared.

module gpio_8bit (
    input             clk,
    input             rst,
    input      [7:0]  dir,
    input      [7:0]  din,
    output reg [7:0]  dout,
    inout      [7:0]  io
);

    // Register sampled GPIO input values
    always @(posedge clk or posedge rst) begin
        if (rst) begin
            dout <= 8'h00;
        end else begin
            dout <= io;
        end
    end

    // Tri-state control for GPIO pins
    // Reset forces all pins to high-impedance.
    assign io[0] = (!rst && dir[0]) ? din[0] : 1'bz;
    assign io[1] = (!rst && dir[1]) ? din[1] : 1'bz;
    assign io[2] = (!rst && dir[2]) ? din[2] : 1'bz;
    assign io[3] = (!rst && dir[3]) ? din[3] : 1'bz;
    assign io[4] = (!rst && dir[4]) ? din[4] : 1'bz;
    assign io[5] = (!rst && dir[5]) ? din[5] : 1'bz;
    assign io[6] = (!rst && dir[6]) ? din[6] : 1'bz;
    assign io[7] = (!rst && dir[7]) ? din[7] : 1'bz;

endmodule