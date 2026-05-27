// 8-bit GPIO module
// dir[i] = 1'b1 : configure io[i] as output and drive din[i]
// dir[i] = 1'b0 : configure io[i] as input  and sample io[i] into dout[i]
//
// Behavior:
// - dout is updated on each rising edge of clk.
// - For output-configured bits, dout reflects the driven value din.
// - For input-configured bits, dout reflects the sampled pin value io.
// - During reset, dout is cleared and all io pins are high-impedance.

module gpio_8bit (
    input             clk,
    input             rst,
    input      [7:0]  dir,
    input      [7:0]  din,
    output reg [7:0]  dout,
    inout      [7:0]  io
);

    // Drive GPIO pins when configured as outputs.
    // Keep all pins high-impedance during reset.
    assign io[0] = (!rst &&  dir[0]) ? din[0] : 1'bz;
    assign io[1] = (!rst &&  dir[1]) ? din[1] : 1'bz;
    assign io[2] = (!rst &&  dir[2]) ? din[2] : 1'bz;
    assign io[3] = (!rst &&  dir[3]) ? din[3] : 1'bz;
    assign io[4] = (!rst &&  dir[4]) ? din[4] : 1'bz;
    assign io[5] = (!rst &&  dir[5]) ? din[5] : 1'bz;
    assign io[6] = (!rst &&  dir[6]) ? din[6] : 1'bz;
    assign io[7] = (!rst &&  dir[7]) ? din[7] : 1'bz;

    // Sample current GPIO state into dout.
    // Output bits read back the value being driven.
    // Input bits read back the external pin value.
    always @(posedge clk or posedge rst) begin
        if (rst) begin
            dout <= 8'h00;
        end else begin
            dout[0] <= dir[0] ? din[0] : io[0];
            dout[1] <= dir[1] ? din[1] : io[1];
            dout[2] <= dir[2] ? din[2] : io[2];
            dout[3] <= dir[3] ? din[3] : io[3];
            dout[4] <= dir[4] ? din[4] : io[4];
            dout[5] <= dir[5] ? din[5] : io[5];
            dout[6] <= dir[6] ? din[6] : io[6];
            dout[7] <= dir[7] ? din[7] : io[7];
        end
    end

endmodule