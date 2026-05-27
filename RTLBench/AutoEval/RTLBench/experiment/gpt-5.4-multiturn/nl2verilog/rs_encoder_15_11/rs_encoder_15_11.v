// rs_encoder_15_11
// 15,11 systematic encoder implemented as a binary cyclic code
// using generator polynomial g(x) = x^4 + x + 1.
// Input : d[10:0]  -> 11-bit message
// Output: c[14:0]  -> 15-bit codeword {data, parity}

module rs_encoder_15_11 (
    input  [10:0] d,
    output reg [14:0] c
);

    reg [14:0] tmp;
    integer i;

    always @* begin
        // Append 4 zeros to the message for polynomial division
        tmp = {d, 4'b0000};

        // Perform modulo-2 division by g(x) = x^4 + x + 1
        for (i = 14; i >= 4; i = i - 1) begin
            if (tmp[i]) begin
                tmp[i]   = 1'b0;           // x^4 term
                tmp[i-3] = tmp[i-3] ^ 1'b1; // x term
                tmp[i-4] = tmp[i-4] ^ 1'b1; // constant term
            end
        end

        // Systematic codeword: original data followed by parity remainder
        c = {d, tmp[3:0]};
    end

endmodule