// 2:1 Multiplexer
module mux_2to1 (
    input  wire d0,
    input  wire d1,
    input  wire sel,
    output wire y
);

    // Select d0 when sel = 0, otherwise select d1
    assign y = sel ? d1 : d0;

endmodule