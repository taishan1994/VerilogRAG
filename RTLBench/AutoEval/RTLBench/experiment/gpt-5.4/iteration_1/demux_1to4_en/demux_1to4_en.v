module demux_1to4_en (
    input  wire       d,    // Data input
    input  wire [1:0] sel,  // 2-bit select input
    input  wire       en,   // Active-high enable
    output reg  [3:0] y     // Demultiplexed outputs
);

    // Combinational 1-to-4 demultiplexer with enable.
    // When en is asserted, input d is routed to the selected output bit.
    // For any invalid/unknown select value, or when en is not exactly 1,
    // all outputs are forced low to avoid X propagation in simulation.
    always @* begin
        y = 4'b0000;

        if (en === 1'b1) begin
            case (sel)
                2'b00: y = {3'b000, d};
                2'b01: y = {2'b00, d, 1'b0};
                2'b10: y = {1'b0, d, 2'b00};
                2'b11: y = {d, 3'b000};
                default: y = 4'b0000;
            endcase
        end
    end

endmodule