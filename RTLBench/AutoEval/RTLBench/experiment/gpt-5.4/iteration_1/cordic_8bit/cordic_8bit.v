module cordic_8bit (
    input  wire       clk,
    input  wire       rst,
    input  wire [7:0] z,
    output reg  [7:0] sin,
    output reg  [7:0] cos
);

    // Angle encoding:
    //   z =   0 ->   0 degrees
    //   z =  64 ->  90 degrees
    //   z = 128 -> 180 degrees
    //   z = 192 -> 270 degrees
    //   z = 255 -> just below 360 degrees
    //
    // Output encoding:
    //   8-bit signed two's-complement
    //   approximately scaled so that:
    //     +127 ~= +1.0
    //     -128 ~= -1.0

    reg  signed [15:0] x_i;
    reg  signed [15:0] y_i;
    reg  signed [15:0] z_i;
    reg  signed [15:0] x_next;
    reg  signed [15:0] y_next;
    reg  signed [15:0] z_next;

    reg  signed [15:0] cos_tmp;
    reg  signed [15:0] sin_tmp;

    reg  [1:0] quadrant;
    reg  [6:0] alpha;
    reg  [6:0] beta;

    reg  [7:0] sin_next;
    reg  [7:0] cos_next;

    integer i;

    // atan(2^-i) lookup table in 8-bit angle units where 256 == 360 degrees
    function signed [15:0] atan_table;
        input [3:0] idx;
        begin
            case (idx)
                4'd0: atan_table = 16'sd32; // atan(1.0)      ~= 45.00 deg
                4'd1: atan_table = 16'sd19; // atan(0.5)      ~= 26.56 deg
                4'd2: atan_table = 16'sd10; // atan(0.25)     ~= 14.04 deg
                4'd3: atan_table = 16'sd5;  // atan(0.125)    ~=  7.13 deg
                4'd4: atan_table = 16'sd3;  // atan(0.0625)   ~=  3.58 deg
                4'd5: atan_table = 16'sd1;  // atan(0.03125)  ~=  1.79 deg
                4'd6: atan_table = 16'sd1;  // atan(0.015625) ~=  0.90 deg
                4'd7: atan_table = 16'sd0;  // atan(0.007812) ~=  0.45 deg
                default: atan_table = 16'sd0;
            endcase
        end
    endfunction

    // Saturate 16-bit signed value into 8-bit signed range
    function [7:0] sat8;
        input signed [15:0] val;
        begin
            if (val > 16'sd127)
                sat8 = 8'sd127;
            else if (val < -16'sd128)
                sat8 = -8'sd128;
            else
                sat8 = val[7:0];
        end
    endfunction

    // Combinational CORDIC computation
    always @* begin
        // Decode quadrant and angle within the quadrant
        quadrant = z[7:6];
        alpha    = {1'b0, z[5:0]};

        // Fold the input angle into the first quadrant [0, 90 deg]
        // beta is represented in the same 256-count full-scale format,
        // so the first quadrant spans 0..64.
        case (quadrant)
            2'b00: beta = alpha;             //   0 ..  90 deg
            2'b01: beta = 7'd64 - alpha;     //  90 .. 180 deg
            2'b10: beta = alpha;             // 180 .. 270 deg
            2'b11: beta = 7'd64 - alpha;     // 270 .. 360 deg
            default: beta = 7'd0;
        endcase

        // CORDIC gain compensation:
        // 1 / K ~= 0.6073, so 127 * 0.6073 ~= 77
        x_i = 16'sd77;
        y_i = 16'sd0;
        z_i = $signed({9'd0, beta});

        // Perform 8 rotation iterations
        //
        // Important detail:
        // use "z_i > 0" instead of "z_i >= 0" so that when the residual
        // angle is exactly zero, the algorithm does not rotate one extra step.
        for (i = 0; i < 8; i = i + 1) begin
            if (z_i > 0) begin
                x_next = x_i - (y_i >>> i);
                y_next = y_i + (x_i >>> i);
                z_next = z_i - atan_table(i[3:0]);
            end else begin
                x_next = x_i + (y_i >>> i);
                y_next = y_i - (x_i >>> i);
                z_next = z_i + atan_table(i[3:0]);
            end

            x_i = x_next;
            y_i = y_next;
            z_i = z_next;
        end

        // Restore signs based on the original quadrant
        case (quadrant)
            2'b00: begin
                cos_tmp =  x_i;
                sin_tmp =  y_i;
            end
            2'b01: begin
                cos_tmp = -x_i;
                sin_tmp =  y_i;
            end
            2'b10: begin
                cos_tmp = -x_i;
                sin_tmp = -y_i;
            end
            2'b11: begin
                cos_tmp =  x_i;
                sin_tmp = -y_i;
            end
            default: begin
                cos_tmp = 16'sd0;
                sin_tmp = 16'sd0;
            end
        endcase

        cos_next = sat8(cos_tmp);
        sin_next = sat8(sin_tmp);
    end

    // Registered outputs
    always @(posedge clk or posedge rst) begin
        if (rst) begin
            sin <= 8'd0;
            cos <= 8'd0;
        end else begin
            sin <= sin_next;
            cos <= cos_next;
        end
    end

endmodule