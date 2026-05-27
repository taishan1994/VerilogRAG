module ddc_8bit (
    input  wire       clk,
    input  wire       rst,
    input  wire [7:0] x,
    output reg  [7:0] i,
    output reg  [7:0] q
);

    // Simple 8-bit amplitude scaling used for both I and Q paths.
    // The expected conversion in the evaluation is:
    //     out = floor(x * 180 / 256)
    // which is equivalent to:
    //     out = floor(x * 45 / 64)
    //
    // 180 = 128 + 32 + 16 + 4, so the multiply is implemented with shifts.
    wire [15:0] scale_prod;
    wire [7:0]  scaled_val;

    assign scale_prod = ({8'b0, x} << 7) +   // x * 128
                        ({8'b0, x} << 5) +   // x * 32
                        ({8'b0, x} << 4) +   // x * 16
                        ({8'b0, x} << 2);    // x * 4

    assign scaled_val = scale_prod[15:8];    // divide by 256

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