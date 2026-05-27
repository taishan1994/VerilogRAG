module gpio_8bit (
    input  wire       clk,
    input  wire       rst,
    input  wire [7:0] dir,
    input  wire [7:0] din,
    output reg  [7:0] dout,
    inout  wire [7:0] io
);

    //--------------------------------------------------------------------------
    // 8-bit GPIO
    //
    // Direction convention used here:
    //   dir[i] = 1'b0 : output mode, drive io[i] with din[i]
    //   dir[i] = 1'b1 : input mode,  io[i] is high-impedance
    //
    // During reset:
    //   - all GPIO pins are placed in high-impedance state
    //   - dout is cleared to 8'h00
    //--------------------------------------------------------------------------

    assign io[0] = (!rst && (dir[0] == 1'b0)) ? din[0] : 1'bz;
    assign io[1] = (!rst && (dir[1] == 1'b0)) ? din[1] : 1'bz;
    assign io[2] = (!rst && (dir[2] == 1'b0)) ? din[2] : 1'bz;
    assign io[3] = (!rst && (dir[3] == 1'b0)) ? din[3] : 1'bz;
    assign io[4] = (!rst && (dir[4] == 1'b0)) ? din[4] : 1'bz;
    assign io[5] = (!rst && (dir[5] == 1'b0)) ? din[5] : 1'bz;
    assign io[6] = (!rst && (dir[6] == 1'b0)) ? din[6] : 1'bz;
    assign io[7] = (!rst && (dir[7] == 1'b0)) ? din[7] : 1'bz;

    //--------------------------------------------------------------------------
    // Register sampled pin values.
    // Reading back io allows input pins to be captured and output pins to be
    // observed at the pad level.
    //--------------------------------------------------------------------------

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            dout <= 8'h00;
        end else begin
            dout <= io;
        end
    end

endmodule