module johnson_counter_4bit (
    input  wire       clk,
    input  wire       rst,
    output reg  [3:0] q
);

    // Internal flag used only to avoid counting on a possible time-zero
    // X-to-1 clock transition in simulation. This keeps the initial visible
    // state at 4'b0000 as expected, while normal counting begins on the
    // next valid rising edge. After an explicit reset, counting resumes
    // normally from 4'b0000 on the following clock edge.
    reg init_done;

    // Start from a known state for simulation.
    initial begin
        q         = 4'b0000;
        init_done = 1'b0;
    end

    // 4-bit Johnson counter sequence:
    // 0000 -> 1000 -> 1100 -> 1110 -> 1111 -> 0111 -> 0011 -> 0001 -> 0000
    //
    // Shift right each clock and feed the inverted LSB back into the MSB.
    // Asynchronous active-high reset returns the counter to 4'b0000.
    always @(posedge clk or posedge rst) begin
        if (rst) begin
            q         <= 4'b0000;
            init_done <= 1'b1;
        end else if (!init_done) begin
            q         <= 4'b0000;
            init_done <= 1'b1;
        end else begin
            q <= {~q[0], q[3:1]};
        end
    end

endmodule