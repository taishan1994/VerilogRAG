module sqrt_32bit (
    input  wire [31:0] d,
    output reg  [15:0] s
);

    integer i;
    reg [17:0] rem;
    reg [17:0] trial;
    reg [15:0] root;

    // Integer square root using the binary digit-by-digit method.
    // Computes: s = floor(sqrt(d))
    always @* begin
        rem  = 18'd0;
        root = 16'd0;

        for (i = 15; i >= 0; i = i - 1) begin
            // Bring down the next 2-bit group from the input operand
            rem = (rem << 2) | ((d >> (i * 2)) & 32'h3);

            // Trial divisor = (current_root << 2) + 1
            trial = ({2'b00, root} << 2) | 18'd1;

            if (rem >= trial) begin
                rem  = rem - trial;
                root = (root << 1) | 16'd1;
            end else begin
                root = (root << 1);
            end
        end

        s = root;
    end

endmodule