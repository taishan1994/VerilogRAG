module pipelined_cordic_16bit (
    input                  clk,
    input                  rst,
    input      [15:0]      z,
    output reg signed [15:0] sin,
    output reg signed [15:0] cos
);

    // 16-stage pipelined CORDIC
    // Angle format: 16-bit binary angle (full scale = 2*pi)
    //   16'h0000 =   0 deg
    //   16'h4000 =  90 deg
    //   16'h8000 = 180 deg
    //   16'hC000 = 270 deg
    //
    // Output format: signed Q1.15

    parameter STAGES = 16;
    parameter IW     = 18;  // internal datapath width

    // CORDIC gain compensation: 0.607252935 * 2^15 ~= 19898
    localparam signed [IW-1:0] X_INIT = 18'sd19898;
    localparam signed [IW-1:0] Y_INIT = 18'sd0;

    reg signed [IW-1:0] x_pipe [0:STAGES];
    reg signed [IW-1:0] y_pipe [0:STAGES];
    reg signed [15:0]   z_pipe [0:STAGES];

    reg                  cos_neg_pipe [0:STAGES];
    reg                  sin_neg_pipe [0:STAGES];

    reg signed [15:0]    z_reduced;
    reg                  cos_neg_init;
    reg                  sin_neg_init;

    integer k;

    // Arctangent lookup table in 16-bit binary-angle format
    function [15:0] atan_const;
        input integer idx;
        begin
            case (idx)
                0  : atan_const = 16'h2000; // atan(2^-0)  = 45.000000 deg
                1  : atan_const = 16'h12E4; // atan(2^-1)  = 26.565051 deg
                2  : atan_const = 16'h09FB; // atan(2^-2)  = 14.036243 deg
                3  : atan_const = 16'h0511; // atan(2^-3)  =  7.125016 deg
                4  : atan_const = 16'h028B; // atan(2^-4)  =  3.576334 deg
                5  : atan_const = 16'h0146; // atan(2^-5)  =  1.789911 deg
                6  : atan_const = 16'h00A3; // atan(2^-6)  =  0.895174 deg
                7  : atan_const = 16'h0051; // atan(2^-7)  =  0.447614 deg
                8  : atan_const = 16'h0029; // atan(2^-8)  =  0.223811 deg
                9  : atan_const = 16'h0014; // atan(2^-9)  =  0.111906 deg
                10 : atan_const = 16'h000A; // atan(2^-10) =  0.055953 deg
                11 : atan_const = 16'h0005; // atan(2^-11) =  0.027976 deg
                12 : atan_const = 16'h0003; // atan(2^-12) =  0.013988 deg
                13 : atan_const = 16'h0001; // atan(2^-13) =  0.006994 deg
                14 : atan_const = 16'h0001; // atan(2^-14) =  0.003497 deg
                default: atan_const = 16'h0000; // atan(2^-15)
            endcase
        end
    endfunction

    // Saturate internal signed value to 16-bit signed Q1.15
    function signed [15:0] sat16;
        input signed [IW-1:0] val;
        begin
            if (val > 18'sd32767)
                sat16 = 16'sh7FFF;
            else if (val < -18'sd32768)
                sat16 = 16'sh8000;
            else
                sat16 = val[15:0];
        end
    endfunction

    // Quadrant mapping so the CORDIC core only sees angles in [-90 deg, +90 deg]
    always @* begin
        case (z[15:14])
            2'b00: begin
                //   0 to  90 deg
                z_reduced    = $signed(z);
                cos_neg_init = 1'b0;
                sin_neg_init = 1'b0;
            end

            2'b01: begin
                //  90 to 180 deg : theta' = 180 - theta
                z_reduced    = $signed(16'h8000 - z);
                cos_neg_init = 1'b1;
                sin_neg_init = 1'b0;
            end

            2'b10: begin
                // 180 to 270 deg : theta' = theta - 180
                z_reduced    = $signed(z - 16'h8000);
                cos_neg_init = 1'b1;
                sin_neg_init = 1'b1;
            end

            default: begin
                // 270 to 360 deg : signed representation is already -90 to 0 deg
                z_reduced    = $signed(z);
                cos_neg_init = 1'b0;
                sin_neg_init = 1'b1;
            end
        endcase
    end

    // Pipeline stage 0: load initial vector and reduced angle
    always @(posedge clk or posedge rst) begin
        if (rst) begin
            x_pipe[0]      <= {IW{1'b0}};
            y_pipe[0]      <= {IW{1'b0}};
            z_pipe[0]      <= 16'sd0;
            cos_neg_pipe[0] <= 1'b0;
            sin_neg_pipe[0] <= 1'b0;
        end else begin
            x_pipe[0]      <= X_INIT;
            y_pipe[0]      <= Y_INIT;
            z_pipe[0]      <= z_reduced;
            cos_neg_pipe[0] <= cos_neg_init;
            sin_neg_pipe[0] <= sin_neg_init;
        end
    end

    // CORDIC pipeline stages
    generate
        genvar i;
        for (i = 0; i < STAGES; i = i + 1) begin : gen_cordic_stages
            localparam [15:0] ATAN_I = atan_const(i);

            always @(posedge clk or posedge rst) begin
                if (rst) begin
                    x_pipe[i+1]      <= {IW{1'b0}};
                    y_pipe[i+1]      <= {IW{1'b0}};
                    z_pipe[i+1]      <= 16'sd0;
                    cos_neg_pipe[i+1] <= 1'b0;
                    sin_neg_pipe[i+1] <= 1'b0;
                end else begin
                    if (z_pipe[i][15] == 1'b0) begin
                        // z >= 0
                        x_pipe[i+1] <= x_pipe[i] - (y_pipe[i] >>> i);
                        y_pipe[i+1] <= y_pipe[i] + (x_pipe[i] >>> i);
                        z_pipe[i+1] <= z_pipe[i] - $signed(ATAN_I);
                    end else begin
                        // z < 0
                        x_pipe[i+1] <= x_pipe[i] + (y_pipe[i] >>> i);
                        y_pipe[i+1] <= y_pipe[i] - (x_pipe[i] >>> i);
                        z_pipe[i+1] <= z_pipe[i] + $signed(ATAN_I);
                    end

                    cos_neg_pipe[i+1] <= cos_neg_pipe[i];
                    sin_neg_pipe[i+1] <= sin_neg_pipe[i];
                end
            end
        end
    endgenerate

    // Registered outputs
    always @(posedge clk or posedge rst) begin
        if (rst) begin
            sin <= 16'sd0;
            cos <= 16'sd0;
        end else begin
            if (sin_neg_pipe[STAGES])
                sin <= sat16(-y_pipe[STAGES]);
            else
                sin <= sat16(y_pipe[STAGES]);

            if (cos_neg_pipe[STAGES])
                cos <= sat16(-x_pipe[STAGES]);
            else
                cos <= sat16(x_pipe[STAGES]);
        end
    end

endmodule