module fir_highpass_4tap (
    input            clk,
    input            rst,
    input      [7:0] x,
    output reg [7:0] y
);

    // 4th-order highpass FIR filter
    // Transfer function coefficients (5 taps):
    // h[0] = -1
    // h[1] = -2
    // h[2] =  6
    // h[3] = -2
    // h[4] = -1
    //
    // Normalized output:
    // y = (-x[n] - 2*x[n-1] + 6*x[n-2] - 2*x[n-3] - x[n-4]) / 8

    // Delay line for previous input samples
    reg signed [7:0] d1;
    reg signed [7:0] d2;
    reg signed [7:0] d3;
    reg signed [7:0] d4;

    // Current input interpreted as signed 8-bit data
    wire signed [7:0] x_s;
    assign x_s = x;

    // Sign-extended versions for arithmetic
    wire signed [11:0] sx0;
    wire signed [11:0] sx1;
    wire signed [11:0] sx2;
    wire signed [11:0] sx3;
    wire signed [11:0] sx4;

    assign sx0 = {{4{x_s[7]}}, x_s};
    assign sx1 = {{4{d1[7]}}, d1};
    assign sx2 = {{4{d2[7]}}, d2};
    assign sx3 = {{4{d3[7]}}, d3};
    assign sx4 = {{4{d4[7]}}, d4};

    reg signed [11:0] acc;
    reg signed [11:0] scaled;
    reg        [7:0]  y_next;

    // Combinational FIR calculation
    always @* begin
        // FIR accumulation
        acc = -sx0
            - (sx1 <<< 1)
            + (sx2 <<< 2) + (sx2 <<< 1)
            - (sx3 <<< 1)
            - sx4;

        // Normalize by 8
        scaled = acc >>> 3;

        // Saturate to signed 8-bit range
        if (scaled > 12'sd127)
            y_next = 8'd127;
        else if (scaled < -12'sd128)
            y_next = 8'h80;
        else
            y_next = scaled[7:0];
    end

    // Sequential logic: shift register and registered output
    always @(posedge clk) begin
        if (rst) begin
            d1 <= 8'sd0;
            d2 <= 8'sd0;
            d3 <= 8'sd0;
            d4 <= 8'sd0;
            y  <= 8'd0;
        end else begin
            y  <= y_next;

            d4 <= d3;
            d3 <= d2;
            d2 <= d1;
            d1 <= x_s;
        end
    end

endmodule