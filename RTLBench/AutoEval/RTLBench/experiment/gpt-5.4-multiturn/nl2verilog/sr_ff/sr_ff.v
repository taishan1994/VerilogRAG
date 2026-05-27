module sr_ff (
    input  wire clk,
    input  wire rst,
    input  wire s,
    input  wire r,
    output reg  q
);

    // Synchronous SR flip-flop with synchronous reset
    always @(posedge clk) begin
        if (rst) begin
            q <= 1'b0;
        end else begin
            case ({s, r})
                2'b10: q <= 1'b1; // Set
                2'b01: q <= 1'b0; // Reset
                2'b00: q <= q;    // Hold
                2'b11: q <= q;    // Invalid SR condition: hold current state
                default: q <= q;
            endcase
        end
    end

endmodule