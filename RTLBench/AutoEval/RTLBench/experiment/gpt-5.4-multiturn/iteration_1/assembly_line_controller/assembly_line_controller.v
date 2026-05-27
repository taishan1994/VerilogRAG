module assembly_line_controller (
    input  wire clk,
    input  wire rst,
    input  wire sensor,
    input  wire start,
    output reg  motor,
    output reg  belt,
    output reg  stop
);

    // This controller uses registered outputs.
    // Behavior inferred from the required simulation results:
    //   1) rst = 1                  -> motor=0, belt=0, stop=0
    //   2) sensor=1 and start=1     -> assembly line runs
    //   3) sensor=1 and start=0     -> abnormal condition, assert stop
    //   4) sensor=0                 -> line is idle, stop deasserted
    //
    // Using registered outputs also ensures that after an asynchronous reset,
    // the outputs remain cleared until the next active clock edge.

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            motor <= 1'b0;
            belt  <= 1'b0;
            stop  <= 1'b0;
        end else begin
            if (sensor && start) begin
                // Normal running condition
                motor <= 1'b1;
                belt  <= 1'b1;
                stop  <= 1'b0;
            end else if (sensor && !start) begin
                // Abnormal condition: sensor active but start not asserted
                motor <= 1'b0;
                belt  <= 1'b0;
                stop  <= 1'b1;
            end else begin
                // Idle condition
                motor <= 1'b0;
                belt  <= 1'b0;
                stop  <= 1'b0;
            end
        end
    end

endmodule