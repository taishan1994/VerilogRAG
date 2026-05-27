module demux_1to16 (
    input        d,
    input  [3:0] sel,
    output reg [15:0] y
);

    // 1-to-16 demultiplexer
    // Routes input d to exactly one output bit selected by sel.
    // If sel contains any unknown (x) or high-impedance (z) bits,
    // all outputs are driven to 0.

    always @(*) begin
        // Default output: all zeros
        y = 16'b0000_0000_0000_0000;

        // Only one output bit is driven by d for valid select values
        case (sel)
            4'd0:  y[0]  = d;
            4'd1:  y[1]  = d;
            4'd2:  y[2]  = d;
            4'd3:  y[3]  = d;
            4'd4:  y[4]  = d;
            4'd5:  y[5]  = d;
            4'd6:  y[6]  = d;
            4'd7:  y[7]  = d;
            4'd8:  y[8]  = d;
            4'd9:  y[9]  = d;
            4'd10: y[10] = d;
            4'd11: y[11] = d;
            4'd12: y[12] = d;
            4'd13: y[13] = d;
            4'd14: y[14] = d;
            4'd15: y[15] = d;
            default: y = 16'b0000_0000_0000_0000;
        endcase
    end

endmodule