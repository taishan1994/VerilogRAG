module div1_5 (
    input  wire clk,
    input  wire rst,
    output wire clk_out
);

    // Separate state/output registers updated on opposite clock edges.
    // Together they create a repeating half-cycle pattern of: 1, 1, 0
    // which corresponds to an output frequency of clk * 2/3 (divide by 1.5).
    reg [1:0] cnt_p;
    reg [1:0] cnt_n;
    reg       out_p;
    reg       out_n;

    // Positive-edge domain:
    // Advance the modulo-3 half-cycle count based on the last negative-edge state.
    always @(posedge clk or posedge rst) begin
        if (rst) begin
            cnt_p <= 2'd0;
            out_p <= 1'b0;
        end else begin
            if (cnt_n == 2'd2)
                cnt_p <= 2'd0;
            else
                cnt_p <= cnt_n + 2'd1;

            // Output is high for count values 1 and 2, low for 0.
            // Since next count after posedge is (cnt_n + 1) mod 3,
            // it is low only when cnt_n == 2.
            out_p <= (cnt_n != 2'd2);
        end
    end

    // Negative-edge domain:
    // Advance the modulo-3 half-cycle count based on the last positive-edge state.
    always @(negedge clk or posedge rst) begin
        if (rst) begin
            cnt_n <= 2'd0;
            out_n <= 1'b0;
        end else begin
            if (cnt_p == 2'd2)
                cnt_n <= 2'd0;
            else
                cnt_n <= cnt_p + 2'd1;

            // Output is high for count values 1 and 2, low for 0.
            // Since next count after negedge is (cnt_p + 1) mod 3,
            // it is low only when cnt_p == 2.
            out_n <= (cnt_p != 2'd2);
        end
    end

    // Use the output generated on the active half-cycle:
    // - out_p while clk is high
    // - out_n while clk is low
    assign clk_out = clk ? out_p : out_n;

endmodule