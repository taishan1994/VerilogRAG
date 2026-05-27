module johnson_counter_4bit (
    input  wire       clk,
    input  wire       rst,
    output reg  [3:0] q
);

    // Internal flag used to keep the initial/reset state visible
    // for one full clock cycle before the Johnson sequence starts.
    reg started;

    // Initialize simulation state.
    initial begin
        q       = 4'b0000;
        started = 1'b0;
    end

    // 4-bit Johnson counter
    // Sequence:
    //   0000 -> 1000 -> 1100 -> 1110 -> 1111 -> 0111 -> 0011 -> 0001 -> 0000
    //
    // Reset behavior:
    //   q is cleared to 0000.
    //
    // Clock behavior:
    //   The first clock after power-up or reset holds q at 0000.
    //   Subsequent clocks advance the Johnson counter sequence.
    always @(posedge clk or posedge rst) begin
        if (rst) begin
            q       <= 4'b0000;
            started <= 1'b0;
        end else if (!started) begin
            q       <= 4'b0000;
            started <= 1'b1;
        end else begin
            q <= {~q[0], q[3:1]};
        end
    end

endmodule