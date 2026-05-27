module cordic_16bit (
    input              clk,
    input              rst,
    input      [15:0]  z,
    output reg [15:0]  sin,
    output reg [15:0]  cos
);

    //--------------------------------------------------------------------------
    // 16-bit CORDIC sine/cosine generator
    //
    // Angle format:
    //   z is interpreted as signed 16-bit phase where:
    //     -32768 = -pi
    //      0     = 0
    //      32767 ~= +pi
    //
    // Output format:
    //   sin and cos are signed 16-bit Q1.15 values.
    //--------------------------------------------------------------------------
    
    // CORDIC gain compensation constant for Q1.15:
    // K = product(1/sqrt(1+2^(-2i))) for i=0..inf ~= 0.607252935
    // K * 2^15 ~= 19898
    localparam signed [17:0] CORDIC_K = 18'sd19898;

    // Internal working signals
    reg signed [17:0] x_work;
    reg signed [17:0] y_work;
    reg signed [17:0] z_work;

    reg signed [17:0] x_next;
    reg signed [17:0] y_next;
    reg signed [17:0] z_next;

    reg signed [15:0] z_in;
    integer i;

    //--------------------------------------------------------------------------
    // Arctangent lookup table in signed 16-bit phase units
    // phase = angle * (32768 / pi)
    //--------------------------------------------------------------------------
    function signed [15:0] atan_table;
        input [4:0] idx;
        begin
            case (idx)
                5'd0  : atan_table = 16'sd8192;  // atan(2^ 0)
                5'd1  : atan_table = 16'sd4836;  // atan(2^-1)
                5'd2  : atan_table = 16'sd2555;  // atan(2^-2)
                5'd3  : atan_table = 16'sd1297;  // atan(2^-3)
                5'd4  : atan_table = 16'sd651;   // atan(2^-4)
                5'd5  : atan_table = 16'sd326;   // atan(2^-5)
                5'd6  : atan_table = 16'sd163;   // atan(2^-6)
                5'd7  : atan_table = 16'sd81;    // atan(2^-7)
                5'd8  : atan_table = 16'sd41;    // atan(2^-8)
                5'd9  : atan_table = 16'sd20;    // atan(2^-9)
                5'd10 : atan_table = 16'sd10;    // atan(2^-10)
                5'd11 : atan_table = 16'sd5;     // atan(2^-11)
                5'd12 : atan_table = 16'sd3;     // atan(2^-12)
                5'd13 : atan_table = 16'sd1;     // atan(2^-13)
                5'd14 : atan_table = 16'sd1;     // atan(2^-14)
                default: atan_table = 16'sd0;    // atan(2^-15) ~ 0 in this format
            endcase
        end
    endfunction

    //--------------------------------------------------------------------------
    // Combinational CORDIC calculation
    //--------------------------------------------------------------------------
    always @* begin
        z_in = z;

        // Range reduction to [-pi/2, +pi/2]
        // If angle is outside this range, shift by pi and invert the initial vector.
        if (z_in > 16'sd16384) begin
            x_work = -CORDIC_K;
            y_work = 18'sd0;
            z_work = z_in + 16'sh8000; // subtract pi in wrapped phase space
        end
        else if (z_in < -16'sd16384) begin
            x_work = -CORDIC_K;
            y_work = 18'sd0;
            z_work = z_in - 16'sh8000; // add pi in wrapped phase space
        end
        else begin
            x_work = CORDIC_K;
            y_work = 18'sd0;
            z_work = z_in;
        end

        // 16 CORDIC iterations
        for (i = 0; i < 16; i = i + 1) begin
            if (z_work >= 0) begin
                x_next = x_work - (y_work >>> i);
                y_next = y_work + (x_work >>> i);
                z_next = z_work - atan_table(i[4:0]);
            end
            else begin
                x_next = x_work + (y_work >>> i);
                y_next = y_work - (x_work >>> i);
                z_next = z_work + atan_table(i[4:0]);
            end

            x_work = x_next;
            y_work = y_next;
            z_work = z_next;
        end
    end

    //--------------------------------------------------------------------------
    // Registered outputs
    //--------------------------------------------------------------------------
    always @(posedge clk or posedge rst) begin
        if (rst) begin
            sin <= 16'd0;
            cos <= 16'd0;
        end
        else begin
            sin <= y_work[15:0];
            cos <= x_work[15:0];
        end
    end

endmodule