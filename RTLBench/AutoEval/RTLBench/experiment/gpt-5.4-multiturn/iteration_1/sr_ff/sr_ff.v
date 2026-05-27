module sr_ff (
    input  wire clk,
    input  wire rst,
    input  wire s,
    input  wire r,
    output reg  q
);

    // Synchronous SR flip-flop with synchronous active-high reset.
    // Priority:
    //   1) rst = 1 : clear q to 0
    //   2) s,r = 10 : set q to 1
    //   3) s,r = 01 : reset q to 0
    //   4) s,r = 00 : hold previous value
    //   5) s,r = 11 : invalid condition, drive unknown
    always @(posedge clk) begin
        if (rst) begin
            q <= 1'b0;
        end else begin
            case ({s, r})
                2'b10: q <= 1'b1; // Set
                2'b01: q <= 1'b0; // Reset
                2'b00: q <= q;    // Hold
                2'b11: q <= 1'bx; // Invalid SR condition
                default: q <= 1'bx;
            endcase
        end
    end

endmodule