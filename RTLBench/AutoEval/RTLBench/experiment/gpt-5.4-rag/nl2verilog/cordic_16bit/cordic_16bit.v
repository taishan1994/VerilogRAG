module cordic_16bit (
    input  wire              clk,
    input  wire              rst,
    input  wire [15:0]       z,
    output wire signed [15:0] sin,
    output wire signed [15:0] cos
);

    // 16-bit CORDIC sine/cosine generator
    // Angle format:
    //   z is an unsigned 16-bit phase word where:
    //   0x0000 = 0
    //   0x4000 = pi/2
    //   0x8000 = pi
    //   0xC000 = 3*pi/2
    //   0xFFFF ~= 2*pi
    //
    // Output format:
    //   sin/cos are signed Q1.15 values.
    //
    // Pipeline latency:
    //   17 clock cycles from input z to output sin/cos.

    localparam integer STAGES = 16;

    // 1 / CORDIC gain in Q1.15
    localparam signed [15:0] K_INV = 16'sh4DBA;

    // Pipeline storage
    reg signed [15:0] x_pipe [0:STAGES];
    reg signed [15:0] y_pipe [0:STAGES];
    reg signed [15:0] z_pipe [0:STAGES];

    reg               sin_neg_pipe [0:STAGES];
    reg               cos_neg_pipe [0:STAGES];

    reg [15:0] z_reduced;
    reg        sin_neg_in;
    reg        cos_neg_in;

    integer k;

    // Arctangent lookup table in 16-bit binary-angle format
    function [15:0] atan_const;
        input integer idx;
        begin
            case (idx)
                0  : atan_const = 16'h2000; // atan(2^ 0)
                1  : atan_const = 16'h12E4; // atan(2^-1)
                2  : atan_const = 16'h09FB; // atan(2^-2)
                3  : atan_const = 16'h0511; // atan(2^-3)
                4  : atan_const = 16'h028B; // atan(2^-4)
                5  : atan_const = 16'h0146; // atan(2^-5)
                6  : atan_const = 16'h00A3; // atan(2^-6)
                7  : atan_const = 16'h0051; // atan(2^-7)
                8  : atan_const = 16'h0029; // atan(2^-8)
                9  : atan_const = 16'h0014; // atan(2^-9)
                10 : atan_const = 16'h000A; // atan(2^-10)
                11 : atan_const = 16'h0005; // atan(2^-11)
                12 : atan_const = 16'h0003; // atan(2^-12)
                13 : atan_const = 16'h0001; // atan(2^-13)
                14 : atan_const = 16'h0001; // atan(2^-14)
                15 : atan_const = 16'h0000; // atan(2^-15)
                default: atan_const = 16'h0000;
            endcase
        end
    endfunction

    // Quadrant reduction:
    // Reduce input angle into first quadrant [0, pi/2],
    // then restore output signs after the CORDIC pipeline.
    always @* begin
        case (z[15:14])
            2'b00: begin
                z_reduced  = z;
                sin_neg_in = 1'b0;
                cos_neg_in = 1'b0;
            end

            2'b01: begin
                z_reduced  = 16'h8000 - z; // pi - z
                sin_neg_in = 1'b0;
                cos_neg_in = 1'b1;
            end

            2'b10: begin
                z_reduced  = z - 16'h8000; // z - pi
                sin_neg_in = 1'b1;
                cos_neg_in = 1'b1;
            end

            default: begin
                z_reduced  = 16'h0000 - z; // 2*pi - z
                sin_neg_in = 1'b1;
                cos_neg_in = 1'b0;
            end
        endcase
    end

    // Pipeline stage 0 initialization
    always @(posedge clk or posedge rst) begin
        if (rst) begin
            for (k = 0; k <= STAGES; k = k + 1) begin
                x_pipe[k]       <= 16'sd0;
                y_pipe[k]       <= 16'sd0;
                z_pipe[k]       <= 16'sd0;
                sin_neg_pipe[k] <= 1'b0;
                cos_neg_pipe[k] <= 1'b0;
            end
        end else begin
            x_pipe[0]       <= K_INV;
            y_pipe[0]       <= 16'sd0;
            z_pipe[0]       <= $signed(z_reduced);
            sin_neg_pipe[0] <= sin_neg_in;
            cos_neg_pipe[0] <= cos_neg_in;
        end
    end

    // CORDIC iteration stages
    genvar i;
    generate
        for (i = 0; i < STAGES; i = i + 1) begin : GEN_CORDIC_STAGE
            localparam [15:0] ATAN_I = atan_const(i);

            always @(posedge clk or posedge rst) begin
                if (rst) begin
                    x_pipe[i+1]       <= 16'sd0;
                    y_pipe[i+1]       <= 16'sd0;
                    z_pipe[i+1]       <= 16'sd0;
                    sin_neg_pipe[i+1] <= 1'b0;
                    cos_neg_pipe[i+1] <= 1'b0;
                end else begin
                    if (z_pipe[i] >= 0) begin
                        x_pipe[i+1] <= x_pipe[i] - (y_pipe[i] >>> i);
                        y_pipe[i+1] <= y_pipe[i] + (x_pipe[i] >>> i);
                        z_pipe[i+1] <= z_pipe[i] - $signed(ATAN_I);
                    end else begin
                        x_pipe[i+1] <= x_pipe[i] + (y_pipe[i] >>> i);
                        y_pipe[i+1] <= y_pipe[i] - (x_pipe[i] >>> i);
                        z_pipe[i+1] <= z_pipe[i] + $signed(ATAN_I);
                    end

                    sin_neg_pipe[i+1] <= sin_neg_pipe[i];
                    cos_neg_pipe[i+1] <= cos_neg_pipe[i];
                end
            end
        end
    endgenerate

    // Final sign correction
    assign sin = sin_neg_pipe[STAGES] ? -y_pipe[STAGES] : y_pipe[STAGES];
    assign cos = cos_neg_pipe[STAGES] ? -x_pipe[STAGES] : x_pipe[STAGES];

endmodule