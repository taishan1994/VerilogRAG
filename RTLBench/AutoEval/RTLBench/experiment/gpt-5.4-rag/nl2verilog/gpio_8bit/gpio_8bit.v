module gpio_8bit (
    input  wire       clk,
    input  wire       rst,
    input  wire [7:0] dir,
    input  wire [7:0] din,
    output reg  [7:0] dout,
    inout  wire [7:0] io
);

    //--------------------------------------------------------------------------
    // GPIO direction control
    // dir[i] = 1'b1 -> drive io[i] with din[i]
    // dir[i] = 1'b0 -> io[i] is high-impedance and can be read through dout[i]
    //--------------------------------------------------------------------------

    assign io[0] = dir[0] ? din[0] : 1'bz;
    assign io[1] = dir[1] ? din[1] : 1'bz;
    assign io[2] = dir[2] ? din[2] : 1'bz;
    assign io[3] = dir[3] ? din[3] : 1'bz;
    assign io[4] = dir[4] ? din[4] : 1'bz;
    assign io[5] = dir[5] ? din[5] : 1'bz;
    assign io[6] = dir[6] ? din[6] : 1'bz;
    assign io[7] = dir[7] ? din[7] : 1'bz;

    //--------------------------------------------------------------------------
    // Input data capture
    // dout reflects the sampled value present on the IO pins.
    // Reset clears dout to 8'h00.
    //--------------------------------------------------------------------------

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            dout <= 8'h00;
        end else begin
            dout <= io;
        end
    end

endmodule