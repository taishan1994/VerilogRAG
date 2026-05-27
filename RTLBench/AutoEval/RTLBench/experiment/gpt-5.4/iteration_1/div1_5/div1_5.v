module div1_5 (
    input  wire clk,
    input  wire rst,
    output wire clk_out
);

    // --------------------------------------------------------------------
    // Divide-by-1.5 clock generator
    //
    // The output changes on both edges of clk, so one output period spans
    // 3 input half-cycles:
    //
    //   clk_out half-cycle pattern: 0, 1, 1, 0, 1, 1, ...
    //
    // This gives:
    //   T(clk_out) = 1.5 * T(clk)
    //   F(clk_out) = F(clk) / 1.5 = (2/3) * F(clk)
    //
    // Implementation method:
    // - A modulo-3 counter advances on each positive edge.
    // - clk_p holds the value used while clk is high.
    // - clk_n holds the value used while clk is low.
    // --------------------------------------------------------------------

    reg [1:0] cnt;
    reg       clk_p;
    reg       clk_n;

    // Positive-edge domain:
    // Generate the output value for the high half-cycle and update mod-3 cnt.
    always @(posedge clk or posedge rst) begin
        if (rst) begin
            cnt   <= 2'd0;
            clk_p <= 1'b0;
        end else begin
            // High-half-cycle pattern for cnt = 0,1,2 : 0,1,1
            case (cnt)
                2'd0: clk_p <= 1'b0;
                2'd1: clk_p <= 1'b1;
                2'd2: clk_p <= 1'b1;
                default: clk_p <= 1'b0;
            endcase

            // Modulo-3 counter
            if (cnt == 2'd2)
                cnt <= 2'd0;
            else
                cnt <= cnt + 2'd1;
        end
    end

    // Negative-edge domain:
    // Generate the output value for the low half-cycle.
    // This uses the counter value already updated at the preceding posedge.
    always @(negedge clk or posedge rst) begin
        if (rst) begin
            clk_n <= 1'b0;
        end else begin
            // Low-half-cycle pattern for cnt = 1,2,0 : 1,0,1
            // Expressed as cnt = 0,1,2 : 1,1,0
            case (cnt)
                2'd0: clk_n <= 1'b1;
                2'd1: clk_n <= 1'b1;
                2'd2: clk_n <= 1'b0;
                default: clk_n <= 1'b0;
            endcase
        end
    end

    // Select the registered value corresponding to the current half-cycle.
    assign clk_out = clk ? clk_p : clk_n;

endmodule