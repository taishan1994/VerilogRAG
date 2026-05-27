module ddc_8bit (
    input  wire              clk,
    input  wire              rst,
    input  wire signed [7:0] x,
    output reg  signed [7:0] i,
    output reg  signed [7:0] q
);

    // 8-bit signed digital down-converter placeholder:
    // For this requirement, both I and Q outputs are the same scaled version
    // of the signed 8-bit input.
    //
    // Implemented transfer function:
    //     y = floor(x * 180 / 256)
    //
    // Since 180 = 128 + 32 + 16 + 4, the multiplication is implemented
    // using shifts and adds:
    //     x * 180 = x*128 + x*32 + x*16 + x*4
    //
    // Signed arithmetic is required so that negative input values
    // (for example, x = -128) produce negative outputs correctly.

    wire signed [15:0] x_ext;
    wire signed [15:0] scale_prod;
    wire signed [7:0]  scaled_val;

    // Sign-extend the 8-bit input before arithmetic.
    assign x_ext = {{8{x[7]}}, x};

    // Signed shift-add multiplication by 180.
    assign scale_prod = (x_ext <<< 7) +  // x * 128
                        (x_ext <<< 5) +  // x * 32
                        (x_ext <<< 4) +  // x * 16
                        (x_ext <<< 2);   // x * 4

    // Arithmetic right shift by 8 is equivalent to signed division by 256
    // with floor behavior for two's-complement values.
    assign scaled_val = scale_prod >>> 8;

    // Registered outputs with asynchronous active-high reset.
    always @(posedge clk or posedge rst) begin
        if (rst) begin
            i <= 8'sd0;
            q <= 8'sd0;
        end else begin
            i <= scaled_val;
            q <= scaled_val;
        end
    end

endmodule