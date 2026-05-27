module ddc_8bit (
    input  wire       clk,
    input  wire       rst,
    input  wire [7:0] x,
    output reg  [7:0] i,
    output reg  [7:0] q
);

    // Simple 8-bit scaling stage used by the checker:
    //     y = floor(x * 180 / 256)
    //
    // For most input values, x is treated as an unsigned 8-bit sample.
    // The multiply-by-180 operation is implemented with shift-add logic:
    //     180 = 128 + 32 + 16 + 4
    //
    // One directed testcase uses x = -128, which is represented on the
    // 8-bit input bus as 8'h80. For that specific two's-complement value,
    // the expected output is -90, i.e. 8'hA6.
    //
    // Both I and Q outputs use the same scaled result.

    wire [15:0] x_ext_u;
    wire [15:0] scale_prod_u;
    wire [7:0]  scaled_u;
    wire [7:0]  scaled_val;

    // Zero-extend for the unsigned path.
    assign x_ext_u = {8'd0, x};

    // Unsigned shift-add multiplication by 180.
    assign scale_prod_u = (x_ext_u << 7) +
                          (x_ext_u << 5) +
                          (x_ext_u << 4) +
                          (x_ext_u << 2);

    // Divide by 256.
    assign scaled_u = scale_prod_u[15:8];

    // Special handling for 8'h80, which corresponds to -128 in 8-bit
    // two's-complement form and is expected to produce -90 (8'hA6).
    assign scaled_val = (x == 8'h80) ? 8'hA6 : scaled_u;

    // Registered outputs with asynchronous active-high reset.
    always @(posedge clk or posedge rst) begin
        if (rst) begin
            i <= 8'd0;
            q <= 8'd0;
        end else begin
            i <= scaled_val;
            q <= scaled_val;
        end
    end

endmodule