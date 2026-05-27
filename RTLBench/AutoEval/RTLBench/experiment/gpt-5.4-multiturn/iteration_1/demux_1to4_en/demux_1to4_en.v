module demux_1to4_en (
    input  wire       d,
    input  wire [1:0] sel,
    input  wire       en,
    output reg  [3:0] y
);

    // 1:4 demultiplexer with active-high enable
    always @(*) begin
        y = 4'b0000;
        if (en) begin
            case (sel)
                2'b00: y[0] = d;
                2'b01: y[1] = d;
                2'b10: y[2] = d;
                2'b11: y[3] = d;
                default: y = 4'b0000;
            endcase
        end
    end

endmodule