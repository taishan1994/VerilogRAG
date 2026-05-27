module round_robin_arbiter_4 (
    input        clk,
    input        rst,
    input  [3:0] req,
    output reg [3:0] gnt
);

    // State encoding
    parameter [2:0] IDLE = 3'b000;
    parameter [2:0] S0   = 3'b001;
    parameter [2:0] S1   = 3'b010;
    parameter [2:0] S2   = 3'b011;
    parameter [2:0] S3   = 3'b100;

    reg [2:0] ps, ns;

    // State register with asynchronous active-high reset
    always @(posedge clk or posedge rst) begin
        if (rst)
            ps <= IDLE;
        else
            ps <= ns;
    end

    // Next-state logic for round-robin arbitration
    always @(*) begin
        case (ps)
            IDLE: begin
                if (req[0])
                    ns = S0;
                else if (req[1])
                    ns = S1;
                else if (req[2])
                    ns = S2;
                else if (req[3])
                    ns = S3;
                else
                    ns = IDLE;
            end

            S0: begin
                if (req[1])
                    ns = S1;
                else if (req[2])
                    ns = S2;
                else if (req[3])
                    ns = S3;
                else if (req[0])
                    ns = S0;
                else
                    ns = IDLE;
            end

            S1: begin
                if (req[2])
                    ns = S2;
                else if (req[3])
                    ns = S3;
                else if (req[0])
                    ns = S0;
                else if (req[1])
                    ns = S1;
                else
                    ns = IDLE;
            end

            S2: begin
                if (req[3])
                    ns = S3;
                else if (req[0])
                    ns = S0;
                else if (req[1])
                    ns = S1;
                else if (req[2])
                    ns = S2;
                else
                    ns = IDLE;
            end

            S3: begin
                if (req[0])
                    ns = S0;
                else if (req[1])
                    ns = S1;
                else if (req[2])
                    ns = S2;
                else if (req[3])
                    ns = S3;
                else
                    ns = IDLE;
            end

            default: begin
                if (req[0])
                    ns = S0;
                else if (req[1])
                    ns = S1;
                else if (req[2])
                    ns = S2;
                else if (req[3])
                    ns = S3;
                else
                    ns = IDLE;
            end
        endcase
    end

    // Grant output logic: one-hot grant based on present state
    always @(*) begin
        case (ps)
            S0:      gnt = 4'b0001;
            S1:      gnt = 4'b0010;
            S2:      gnt = 4'b0100;
            S3:      gnt = 4'b1000;
            default: gnt = 4'b0000;
        endcase
    end

endmodule