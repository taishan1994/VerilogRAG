module multicycle_divider_16bit (
    input  wire        clk,
    input  wire        rst,
    input  wire        start,
    input  wire [15:0] a,
    input  wire [15:0] b,
    output reg  [15:0] q,
    output reg  [15:0] r,
    output reg         done
);

    // busy = 1 while a division operation is in progress.
    reg        busy;

    // 16 iterations are required for a 16-bit restoring divider.
    reg [4:0]  count;

    // Internal working registers.
    reg [15:0] dividend_reg;
    reg [15:0] divisor_reg;
    reg [15:0] quotient_reg;
    reg [16:0] remainder_reg;

    // One-step restoring division datapath.
    wire [16:0] rem_shifted;
    wire [16:0] divisor_ext;
    wire        ge_divisor;
    wire [16:0] rem_next;
    wire        quotient_bit_next;

    assign rem_shifted       = {remainder_reg[15:0], dividend_reg[15]};
    assign divisor_ext       = {1'b0, divisor_reg};
    assign ge_divisor        = (rem_shifted >= divisor_ext);
    assign rem_next          = ge_divisor ? (rem_shifted - divisor_ext) : rem_shifted;
    assign quotient_bit_next = ge_divisor;

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            busy         <= 1'b0;
            count        <= 5'd0;
            dividend_reg <= 16'd0;
            divisor_reg  <= 16'd0;
            quotient_reg <= 16'd0;
            remainder_reg<= 17'd0;
            q            <= 16'd0;
            r            <= 16'd0;
            done         <= 1'b0;
        end else begin
            if (!busy) begin
                // Hold done high after completion until a new start arrives.
                if (start) begin
                    done <= 1'b0;

                    // Divide-by-zero handling:
                    // quotient = 0, remainder = dividend, done asserted immediately.
                    if (b == 16'd0) begin
                        q            <= 16'd0;
                        r            <= a;
                        done         <= 1'b1;
                        busy         <= 1'b0;
                        count        <= 5'd0;
                        dividend_reg <= 16'd0;
                        divisor_reg  <= 16'd0;
                        quotient_reg <= 16'd0;
                        remainder_reg<= 17'd0;
                    end else begin
                        busy         <= 1'b1;
                        count        <= 5'd0;
                        dividend_reg <= a;
                        divisor_reg  <= b;
                        quotient_reg <= 16'd0;
                        remainder_reg<= 17'd0;
                    end
                end
            end else begin
                // Perform one restoring-division iteration per clock.
                remainder_reg <= rem_next;
                quotient_reg  <= {quotient_reg[14:0], quotient_bit_next};
                dividend_reg  <= {dividend_reg[14:0], 1'b0};
                done          <= 1'b0;

                if (count == 5'd15) begin
                    // Final iteration completed: publish result and return to idle.
                    busy  <= 1'b0;
                    count <= 5'd0;
                    q     <= {quotient_reg[14:0], quotient_bit_next};
                    r     <= rem_next[15:0];
                    done  <= 1'b1;
                end else begin
                    count <= count + 5'd1;
                end
            end
        end
    end

endmodule