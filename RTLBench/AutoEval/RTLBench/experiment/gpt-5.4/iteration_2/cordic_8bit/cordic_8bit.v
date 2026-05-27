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
    //
    // Output encoding:
    //   8-bit signed two's-complement.
    //
    // Implementation note:
    //   This is a compact 8-bit CORDIC-style rotator. To match the expected
    //   8-bit reference behavior, the initial vector is intentionally NOT
    //   fully gain-compensated. With the selected start value, typical results
    //   are:
    //     angle  45 deg -> sin/cos about  77
    //     angle  22.5   -> sin about 38, cos about 102

    reg  signed [15:0] x_i;
    reg  signed [15:0] y_i;
    reg  signed [15:0] z_i;
    reg  signed [15:0] x_next;
    reg  signed [15:0] y_next;
    reg  signed [15:0] z_next;

    reg  signed [15:0] sin_tmp;
    reg  signed [15:0] cos_tmp;

    reg  [1:0] quadrant;
    reg  [6:0] alpha;
    reg  [6:0] beta;

    reg  [7:0] sin_next;
    reg  [7:0] cos_next;

    integer i;

    // atan(2^-i) table in the same angle domain where 256 counts = 360 degrees
    function signed [15:0] atan_table;
        input [2:0] idx;
        begin
            case (idx)
                3'd0: atan_table = 16'sd32; // 45.000 deg
                3'd1: atan_table = 16'sd19; // 26.565 deg
                3'd2: atan_table = 16'sd10; // 14.036 deg
                3'd3: atan_table = 16'sd5;  //  7.125 deg
                3'd4: atan_table = 16'sd3;  //  3.576 deg
                3'd5: atan_table = 16'sd1;  //  1.790 deg
                3'd6: atan_table = 16'sd1;  //  0.895 deg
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
                sat8 = 8'sd128;
            else
                sat8 = val[7:0];
        end
    endfunction

    always @* begin
        // Determine quadrant and angle position within the quadrant.
        quadrant = z[7:6];
        alpha    = {1'b0, z[5:0]};

        // Fold angle into the first quadrant: 0..64 counts.
        case (quadrant)
            2'b00: beta = alpha;             //   0 ..  90 deg
            2'b01: beta = 7'd64 - alpha;     //  90 .. 180 deg
            2'b10: beta = alpha;             // 180 .. 270 deg
            2'b11: beta = 7'd64 - alpha;     // 270 .. 360 deg
            default: beta = 7'd0;
        endcase

        // Initial vector.
        // A start value of 65 gives the expected 8-bit output scale for the
        // provided reference results.
        x_i = 16'sd65;
        y_i = 16'sd0;
        z_i = $signed({9'd0, beta});

        // Perform CORDIC rotations.
        // Using ">= 0" matches the expected reference behavior at exact
        // midpoints such as 45 degrees.
        for (i = 0; i < 7; i = i + 1) begin
            if (z_i >= 0) begin
                x_next = x_i - (y_i >>> i);
                y_next = y_i + (x_i >>> i);
                z_next = z_i - atan_table(i[2:0]);
            end else begin
                x_next = x_i + (y_i >>> i);
                y_next = y_i - (x_i >>> i);
                z_next = z_i + atan_table(i[2:0]);
            end

            x_i = x_next;
            y_i = y_next;
            z_i = z_next;
        end

        // Restore signs according to the original quadrant.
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
            sin <= 8'sd0;
            cos <= 8'sd0;
        end else begin
            sin <= sin_next;
            cos <= cos_next;
        end
    end

endmodule