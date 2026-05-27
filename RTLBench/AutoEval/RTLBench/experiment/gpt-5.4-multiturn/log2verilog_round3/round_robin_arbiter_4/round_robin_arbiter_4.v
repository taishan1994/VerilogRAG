module round_robin_arbiter_4 (
    input              clk,
    input              rst,
    input      [3:0]   req,
    output reg [3:0]   gnt
);

    // Stores the index of the last granted requester.
    // After reset, set to 3 so requester 0 gets highest priority first.
    reg [1:0] last_grant;
    reg [1:0] next_last_grant;
    reg [3:0] next_gnt;

    // Combinational round-robin grant logic
    always @(*) begin
        // Default assignments
        next_gnt        = 4'b0000;
        next_last_grant = last_grant;

        case (last_grant)
            2'd0: begin
                if (req[1]) begin
                    next_gnt        = 4'b0010;
                    next_last_grant = 2'd1;
                end else if (req[2]) begin
                    next_gnt        = 4'b0100;
                    next_last_grant = 2'd2;
                end else if (req[3]) begin
                    next_gnt        = 4'b1000;
                    next_last_grant = 2'd3;
                end else if (req[0]) begin
                    next_gnt        = 4'b0001;
                    next_last_grant = 2'd0;
                end
            end

            2'd1: begin
                if (req[2]) begin
                    next_gnt        = 4'b0100;
                    next_last_grant = 2'd2;
                end else if (req[3]) begin
                    next_gnt        = 4'b1000;
                    next_last_grant = 2'd3;
                end else if (req[0]) begin
                    next_gnt        = 4'b0001;
                    next_last_grant = 2'd0;
                end else if (req[1]) begin
                    next_gnt        = 4'b0010;
                    next_last_grant = 2'd1;
                end
            end

            2'd2: begin
                if (req[3]) begin
                    next_gnt        = 4'b1000;
                    next_last_grant = 2'd3;
                end else if (req[0]) begin
                    next_gnt        = 4'b0001;
                    next_last_grant = 2'd0;
                end else if (req[1]) begin
                    next_gnt        = 4'b0010;
                    next_last_grant = 2'd1;
                end else if (req[2]) begin
                    next_gnt        = 4'b0100;
                    next_last_grant = 2'd2;
                end
            end

            2'd3: begin
                if (req[0]) begin
                    next_gnt        = 4'b0001;
                    next_last_grant = 2'd0;
                end else if (req[1]) begin
                    next_gnt        = 4'b0010;
                    next_last_grant = 2'd1;
                end else if (req[2]) begin
                    next_gnt        = 4'b0100;
                    next_last_grant = 2'd2;
                end else if (req[3]) begin
                    next_gnt        = 4'b1000;
                    next_last_grant = 2'd3;
                end
            end

            default: begin
                next_gnt        = 4'b0000;
                next_last_grant = 2'd3;
            end
        endcase
    end

    // Sequential logic for registered grant output and pointer update
    always @(posedge clk or posedge rst) begin
        if (rst) begin
            gnt        <= 4'b0000;
            last_grant <= 2'd3;
        end else begin
            gnt        <= next_gnt;
            last_grant <= next_last_grant;
        end
    end

endmodule