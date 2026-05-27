module sqrt_32bit (
    input  [31:0] d,
    output [15:0] s
);

    reg [15:0] s;

    integer i;
    reg [17:0] remainder;
    reg [17:0] trial;
    reg [15:0] root;
    reg [1:0]  next_bits;

    // Combinational unsigned integer square root
    // Calculates s = floor(sqrt(d))
    always @* begin
        remainder = 18'd0;
        root      = 16'd0;

        // Process 2 input bits per iteration, from MSB to LSB
        for (i = 0; i < 16; i = i + 1) begin
            next_bits = (d >> (30 - (i * 2))) & 32'h3;
            remainder = (remainder << 2) | next_bits;

            // Trial divisor for restoring square-root algorithm
            trial = ({2'b00, root} << 2) | 18'd1;

            if (remainder >= trial) begin
                remainder = remainder - trial;
                root      = (root << 1) | 16'd1;
            end
            else begin
                root      = (root << 1);
            end
        end

        s = root;
    end

endmodule