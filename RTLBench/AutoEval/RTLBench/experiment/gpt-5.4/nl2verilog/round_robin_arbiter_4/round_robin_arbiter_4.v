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

    reg [2:0] state;
    reg [2:0] next_state;

    // State register with active-high asynchronous reset
    always @(posedge clk or posedge rst) begin
        if (rst)
            state <= IDLE;
        else
            state <= next_state;
    end

    // Next-state logic for round-robin arbitration
    always @(*) begin
        case (state)
            IDLE: begin
                if (req[0])
                    next_state = S0;
                else if (req[1])
                    next_state = S1;
                else if (req[2])
                    next_state = S2;
                else if (req[3])
                    next_state = S3;
                else
                    next_state = IDLE;
            end

            S0: begin
                if (req[1])
                    next_state = S1;
                else if (req[2])
                    next_state = S2;
                else if (req[3])
                    next_state = S3;
                else if (req[0])
                    next_state = S0;
                else
                    next_state = IDLE;
            end

            S1: begin
                if (req[2])
                    next_state = S2;
                else if (req[3])
                    next_state = S3;
                else if (req[0])
                    next_state = S0;
                else if (req[1])
                    next_state = S1;
                else
                    next_state = IDLE;
            end

            S2: begin
                if (req[3])
                    next_state = S3;
                else if (req[0])
                    next_state = S0;
                else if (req[1])
                    next_state = S1;
                else if (req[2])
                    next_state = S2;
                else
                    next_state = IDLE;
            end

            S3: begin
                if (req[0])
                    next_state = S0;
                else if (req[1])
                    next_state = S1;
                else if (req[2])
                    next_state = S2;
                else if (req[3])
                    next_state = S3;
                else
                    next_state = IDLE;
            end

            default: begin
                if (req[0])
                    next_state = S0;
                else if (req[1])
                    next_state = S1;
                else if (req[2])
                    next_state = S2;
                else if (req[3])
                    next_state = S3;
                else
                    next_state = IDLE;
            end
        endcase
    end

    // Grant output logic: one-hot grant based on current state
    always @(*) begin
        case (state)
            S0:      gnt = 4'b0001;
            S1:      gnt = 4'b0010;
            S2:      gnt = 4'b0100;
            S3:      gnt = 4'b1000;
            default: gnt = 4'b0000;
        endcase
    end

endmodule