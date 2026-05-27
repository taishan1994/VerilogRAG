module div1_5 (
    input  clk,
    input  rst,
    output clk_out
);

    // 2-bit modulo-3 counter updated on the rising edge of clk
    reg [1:0] cnt;

    // Registers that hold the output value for each half-cycle
    reg clk_p;
    reg clk_n;

    // Rising-edge logic:
    // Generates output value for the high phase of clk and advances mod-3 count
    always @(posedge clk or posedge rst) begin
        if (rst) begin
            cnt   <= 2'd0;
            clk_p <= 1'b0;
        end else begin
            // Output pattern on positive half-cycles: 1,0,1,...
            case (cnt)
                2'd0: clk_p <= 1'b1;
                2'd1: clk_p <= 1'b0;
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

    // Falling-edge logic:
    // Generates output value for the low phase of clk
    always @(negedge clk or posedge rst) begin
        if (rst) begin
            clk_n <= 1'b0;
        end else begin
            // Output pattern on negative half-cycles: 1,0,1,...
            // Based on cnt value already updated at the preceding posedge
            case (cnt)
                2'd0: clk_n <= 1'b1;
                2'd1: clk_n <= 1'b1;
                2'd2: clk_n <= 1'b0;
                default: clk_n <= 1'b0;
            endcase
        end
    end

    // Select the half-cycle output based on the current level of clk
    assign clk_out = clk ? clk_p : clk_n;

endmodule