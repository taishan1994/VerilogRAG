module demux_1to16 (
    input        d,
    input  [3:0] sel,
    output reg [15:0] y
);

    // 1:16 demultiplexer
    // When d is logic 1, route it to exactly one output selected by sel.
    // For any unknown/high-impedance select value, drive all outputs low.
    // When d is not logic 1, drive all outputs low.

    always @* begin
        y = 16'b0000_0000_0000_0000;

        if (d === 1'b1) begin
            case (sel)
                4'b0000: y = 16'b0000_0000_0000_0001;
                4'b0001: y = 16'b0000_0000_0000_0010;
                4'b0010: y = 16'b0000_0000_0000_0100;
                4'b0011: y = 16'b0000_0000_0000_1000;
                4'b0100: y = 16'b0000_0000_0001_0000;
                4'b0101: y = 16'b0000_0000_0010_0000;
                4'b0110: y = 16'b0000_0000_0100_0000;
                4'b0111: y = 16'b0000_0000_1000_0000;
                4'b1000: y = 16'b0000_0001_0000_0000;
                4'b1001: y = 16'b0000_0010_0000_0000;
                4'b1010: y = 16'b0000_0100_0000_0000;
                4'b1011: y = 16'b0000_1000_0000_0000;
                4'b1100: y = 16'b0001_0000_0000_0000;
                4'b1101: y = 16'b0010_0000_0000_0000;
                4'b1110: y = 16'b0100_0000_0000_0000;
                4'b1111: y = 16'b1000_0000_0000_0000;
                default: y = 16'b0000_0000_0000_0000;
            endcase
        end
    end

endmodule