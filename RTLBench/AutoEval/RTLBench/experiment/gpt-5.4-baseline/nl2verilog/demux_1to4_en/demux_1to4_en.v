module demux_1to4_en (
    input        d,
    input  [1:0] sel,
    input        en,
    output [3:0] y
);

    // 1:4 demultiplexer with active-high enable
    // When en = 1, input d is routed to one selected output bit.
    // When en = 0, all outputs are driven low.
    assign y = en ? (4'b0001 << sel) & {4{d}} : 4'b0000;

endmodule