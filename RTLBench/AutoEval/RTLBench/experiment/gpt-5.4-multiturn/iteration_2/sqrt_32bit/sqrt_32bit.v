// 32-bit unsigned integer square root
// Computes floor(sqrt(d)) for a 32-bit unsigned input.

module sqrt_32bit (
    input  [31:0] d,
    output reg [15:0] s
);

    integer i;
    reg [31:0] d_work;
    reg [17:0] rem;
    reg [15:0] root;
    reg [17:0] trial;

    always @* begin
        // Initialize working variables
        d_work = d;
        rem    = 18'd0;
        root   = 16'd0;
        trial  = 18'd0;

        // Digit-by-digit binary square root algorithm
        // Processes 2 input bits per iteration, from MSB to LSB
        for (i = 0; i < 16; i = i + 1) begin
            // Bring down the next 2 bits from the input
            rem = {rem[15:0], d_work[31:30]};
            d_work = {d_work[29:0], 2'b00};

            // Shift root left by 1 to make room for next bit
            root = root << 1;

            // Trial divisor = (root << 1) + 1
            trial = {1'b0, root, 1'b1};

            // Compare and subtract if possible
            if (rem >= trial) begin
                rem  = rem - trial;
                root = root + 16'd1;
            end
        end

        // Final integer square root result
        s = root;
    end

endmodule