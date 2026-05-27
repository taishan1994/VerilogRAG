module johnson_counter_4bit (
    input  wire       clk,
    input  wire       rst,
    output reg  [3:0] q
);

    // Internal flag used to keep the initial visible state at 4'b0000.
    // It also guards against a possible time-zero X-to-1 clock transition
    // in simulation, which could otherwise advance the counter immediately.
    reg init_done;

    // Initialize the counter to a known state for simulation.
    initial begin
        q         = 4'b0000;
        init_done = 1'b0;
    end

    // 4-bit Johnson counter sequence:
    // 0000 -> 1000 -> 1100 -> 1110 -> 1111 -> 0111 -> 0011 -> 0001 -> 0000
    //
    // On each rising clock edge, shift right and feed back the inverted LSB
    // into the MSB. Reset is asynchronous and active high.
    always @(posedge clk or posedge rst) begin
        if (rst === 1'b1) begin
            q         <= 4'b0000;
            init_done <= 1'b1;
        end else if (init_done !== 1'b1) begin
            q         <= 4'b0000;
            init_done <= 1'b1;
        end else begin
            q <= {~q[0], q[3:1]};
        end
    end

endmodule