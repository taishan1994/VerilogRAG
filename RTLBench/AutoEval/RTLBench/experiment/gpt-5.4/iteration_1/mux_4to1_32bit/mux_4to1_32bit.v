module mux_4to1_32bit (
    input  wire [31:0] d0,
    input  wire [31:0] d1,
    input  wire [31:0] d2,
    input  wire [31:0] d3,
    input  wire [1:0]  sel,
    output wire [31:0] y
);

    // 32-bit 4:1 multiplexer
    assign y = (sel == 2'b00) ? d0 :
               (sel == 2'b01) ? d1 :
               (sel == 2'b10) ? d2 :
                                d3;

endmodule