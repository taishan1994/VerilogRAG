module ring_counter_16bit (
    input  wire       clk,
    input  wire       rst,
    output reg [15:0] q
);

    // 16-bit ring counter
    // - Asynchronous active-high reset
    // - On reset, initialize to one-hot value 16'h0001
    // - On each rising edge of clk, rotate the bit pattern right by 1:
    //     16'h0001 -> 16'h8000 -> 16'h4000 -> ... -> 16'h0001
    always @(posedge clk or posedge rst) begin
        if (rst) begin
            q <= 16'h0001;
        end else begin
            q <= {q[0], q[15:1]};
        end
    end

endmodule