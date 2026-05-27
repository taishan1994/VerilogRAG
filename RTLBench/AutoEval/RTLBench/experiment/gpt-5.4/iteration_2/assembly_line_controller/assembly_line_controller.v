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
    // Reset behavior:
    //   - rst is treated as an active-low asynchronous reset.
    // Normal behavior:
    //   - When start=1 and sensor=1, the line runs: motor=1, belt=1, stop=0.
    // Abnormal behavior:
    //   - When sensor=1 while start=0, this is treated as an abnormal condition
    //     and the controller asserts stop=1 while turning motor and belt off.
    // Idle behavior:
    //   - In all other cases, all outputs remain deasserted.

    always @(posedge clk or negedge rst) begin
        if (!rst) begin
            motor <= 1'b0;
            belt  <= 1'b0;
            stop  <= 1'b0;
        end else begin
            if (start && sensor) begin
                motor <= 1'b1;
                belt  <= 1'b1;
                stop  <= 1'b0;
            end else if (sensor && !start) begin
                motor <= 1'b0;
                belt  <= 1'b0;
                stop  <= 1'b1;
            end else begin
                motor <= 1'b0;
                belt  <= 1'b0;
                stop  <= 1'b0;
            end
        end
    end

endmodule