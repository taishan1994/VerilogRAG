module ddc_32bit (
    input               clk,
    input               rst,
    input      [31:0]   x,
    output reg [31:0]   i,
    output reg [31:0]   q
);

    // 4-phase local oscillator at Fs/4.
    // The mixer sequence implements:
    //   n=0: I = +x, Q =  0
    //   n=1: I =  0, Q = -x
    //   n=2: I = -x, Q =  0
    //   n=3: I =  0, Q = +x
    localparam [1:0] PHASE_0 = 2'd0;
    localparam [1:0] PHASE_1 = 2'd1;
    localparam [1:0] PHASE_2 = 2'd2;
    localparam [1:0] PHASE_3 = 2'd3;

    reg  [1:0] phase;
    wire signed [31:0] x_s;

    assign x_s = x;

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            phase <= PHASE_0;
            i     <= 32'd0;
            q     <= 32'd0;
        end else begin
            case (phase)
                PHASE_0: begin
                    i     <= x_s;
                    q     <= 32'sd0;
                    phase <= PHASE_1;
                end

                PHASE_1: begin
                    i     <= 32'sd0;
                    q     <= -x_s;
                    phase <= PHASE_2;
                end

                PHASE_2: begin
                    i     <= -x_s;
                    q     <= 32'sd0;
                    phase <= PHASE_3;
                end

                PHASE_3: begin
                    i     <= 32'sd0;
                    q     <= x_s;
                    phase <= PHASE_0;
                end

                default: begin
                    // Recover safely if phase becomes unknown in simulation.
                    i     <= 32'd0;
                    q     <= 32'd0;
                    phase <= PHASE_0;
                end
            endcase
        end
    end

endmodule