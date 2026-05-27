module sr_ff (
    input  wire clk,
    input  wire rst,
    input  wire s,
    input  wire r,
    output reg  q
);

    // Synchronous SR flip-flop with active-high reset
    always @(posedge clk) begin
        if (rst) begin
            q <= 1'b0;
        end else begin
            case ({s, r})
                2'b00: q <= q;      // Hold state
                2'b01: q <= 1'b0;   // Reset
                2'b10: q <= 1'b1;   // Set
                2'b11: q <= 1'b0;   // Invalid SR condition; drive to 0
                default: q <= q;
            endcase
        end
    end

endmodule