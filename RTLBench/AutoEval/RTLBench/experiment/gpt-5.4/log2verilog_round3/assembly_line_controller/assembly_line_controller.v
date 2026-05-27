module assembly_line_controller (
    input  wire clk,
    input  wire rst,
    input  wire sensor,
    input  wire start,
    output reg  motor,
    output reg  belt,
    output reg  stop
);

    // Assembly line controller
    // Behavior:
    //   - When rst=1, force all outputs low.
    //   - When sensor=1 and start=1, the line runs:
    //       motor=1, belt=1, stop=0
    //   - When sensor=1 and start=0, treat this as an abnormal condition:
    //       motor=0, belt=0, stop=1
    //   - In all other cases, keep outputs deasserted.
    //
    // Note:
    //   - The interface includes clk as required, but the specified behavior
    //     is purely input-driven, so outputs are implemented combinationally.

    always @(*) begin
        if (rst) begin
            motor = 1'b0;
            belt  = 1'b0;
            stop  = 1'b0;
        end else if (sensor && start) begin
            motor = 1'b1;
            belt  = 1'b1;
            stop  = 1'b0;
        end else if (sensor && !start) begin
            motor = 1'b0;
            belt  = 1'b0;
            stop  = 1'b1;
        end else begin
            motor = 1'b0;
            belt  = 1'b0;
            stop  = 1'b0;
        end
    end

endmodule