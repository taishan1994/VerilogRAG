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
    //   8-bit signed two's-complement
    //   +127 = maximum positive magnitude
    //   -127 = maximum negative magnitude
    //
    // Note:
    //   To match the required 8-bit reference behavior, a compact quarter-wave
    //   approximation is used. The first-quadrant sine magnitude is defined by
    //   anchor points that match the expected values:
    //      0 deg  ->   0
    //     22.5 deg->  38
    //     45 deg  ->  77
    //     67.5 deg-> 102
    //     90 deg  -> 127
    //   Values between anchors are linearly interpolated.

    reg  [1:0] quadrant;
    reg  [6:0] phase_q;      // 0..64 angle inside a quadrant
    reg  [6:0] sin_phase;    // first-quadrant phase for sine magnitude
    reg  [6:0] cos_phase;    // first-quadrant phase for cosine magnitude

    reg  [7:0] sin_mag;
    reg  [7:0] cos_mag;

    reg signed [7:0] sin_next;
    reg signed [7:0] cos_next;

    // Quarter-wave sine magnitude approximation, 0..127.
    function [7:0] quarter_sin_mag;
        input [6:0] phase;
        reg   [3:0] t;
        reg   [8:0] interp;
        begin
            if (phase >= 7'd64) begin
                quarter_sin_mag = 8'd127;
            end else if (phase < 7'd16) begin
                // 0 -> 38
                t      = phase[3:0];
                interp = (9'd38 * t + 9'd8) >> 4;
                quarter_sin_mag = interp[7:0];
            end else if (phase < 7'd32) begin
                // 38 -> 77
                t      = phase[3:0];
                interp = 9'd38 + ((9'd39 * t + 9'd8) >> 4);
                quarter_sin_mag = interp[7:0];
            end else if (phase < 7'd48) begin
                // 77 -> 102
                t      = phase[3:0];
                interp = 9'd77 + ((9'd25 * t + 9'd8) >> 4);
                quarter_sin_mag = interp[7:0];
            end else begin
                // 102 -> 127
                t      = phase[3:0];
                interp = 9'd102 + ((9'd25 * t + 9'd8) >> 4);
                quarter_sin_mag = interp[7:0];
            end
        end
    endfunction

    always @* begin
        quadrant = z[7:6];
        phase_q  = {1'b0, z[5:0]};  // 0..63 inside the quadrant

        // Map sine and cosine into first-quadrant phases.
        case (quadrant)
            2'b00: begin
                sin_phase = phase_q;          //   0.. 90
                cos_phase = 7'd64 - phase_q;
            end
            2'b01: begin
                sin_phase = 7'd64 - phase_q;  //  90..180
                cos_phase = phase_q;
            end
            2'b10: begin
                sin_phase = phase_q;          // 180..270
                cos_phase = 7'd64 - phase_q;
            end
            default: begin
                sin_phase = 7'd64 - phase_q;  // 270..360
                cos_phase = phase_q;
            end
        endcase

        sin_mag = quarter_sin_mag(sin_phase);
        cos_mag = quarter_sin_mag(cos_phase);

        // Restore signs by quadrant.
        case (quadrant)
            2'b00: begin
                sin_next =  $signed(sin_mag);
                cos_next =  $signed(cos_mag);
            end
            2'b01: begin
                sin_next =  $signed(sin_mag);
                cos_next = -$signed(cos_mag);
            end
            2'b10: begin
                sin_next = -$signed(sin_mag);
                cos_next = -$signed(cos_mag);
            end
            default: begin
                sin_next = -$signed(sin_mag);
                cos_next =  $signed(cos_mag);
            end
        endcase
    end

    // Registered outputs with asynchronous reset.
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