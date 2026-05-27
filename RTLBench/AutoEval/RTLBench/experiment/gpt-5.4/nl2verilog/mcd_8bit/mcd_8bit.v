module mcd_8bit (
    input              clk,
    input              rst,
    input      [7:0]   a,
    input      [7:0]   b,
    output reg [15:0]  mcd_out
);

    // State encoding
    localparam [1:0] IDLE = 2'd0,
                     CALC = 2'd1,
                     DONE = 2'd2;

    reg [1:0] state;

    // Working registers for Euclidean subtraction method
    reg [7:0] x;
    reg [7:0] y;
    reg [7:0] result;

    // Registers to detect input changes
    reg [7:0] a_d;
    reg [7:0] b_d;

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            state   <= IDLE;
            x       <= 8'd0;
            y       <= 8'd0;
            result  <= 8'd0;
            a_d     <= 8'd0;
            b_d     <= 8'd0;
            mcd_out <= 16'd0;
        end else begin
            case (state)
                IDLE: begin
                    // Latch new inputs and start calculation
                    a_d <= a;
                    b_d <= b;
                    x   <= a;
                    y   <= b;

                    // Handle zero-input cases directly
                    if (a == 8'd0 && b == 8'd0) begin
                        result  <= 8'd0;
                        mcd_out <= 16'd0;
                        state   <= DONE;
                    end else if (a == 8'd0) begin
                        result  <= b;
                        mcd_out <= {8'd0, b};
                        state   <= DONE;
                    end else if (b == 8'd0) begin
                        result  <= a;
                        mcd_out <= {8'd0, a};
                        state   <= DONE;
                    end else begin
                        state <= CALC;
                    end
                end

                CALC: begin
                    // Euclidean algorithm using repeated subtraction
                    if (x > y) begin
                        x <= x - y;
                    end else if (y > x) begin
                        y <= y - x;
                    end else begin
                        // x == y => GCD found
                        result  <= x;
                        mcd_out <= {8'd0, x};
                        state   <= DONE;
                    end
                end

                DONE: begin
                    // Hold result unless inputs change, then restart computation
                    mcd_out <= {8'd0, result};

                    if ((a != a_d) || (b != b_d)) begin
                        a_d <= a;
                        b_d <= b;
                        x   <= a;
                        y   <= b;

                        if (a == 8'd0 && b == 8'd0) begin
                            result  <= 8'd0;
                            mcd_out <= 16'd0;
                            state   <= DONE;
                        end else if (a == 8'd0) begin
                            result  <= b;
                            mcd_out <= {8'd0, b};
                            state   <= DONE;
                        end else if (b == 8'd0) begin
                            result  <= a;
                            mcd_out <= {8'd0, a};
                            state   <= DONE;
                        end else begin
                            state <= CALC;
                        end
                    end
                end

                default: begin
                    state   <= IDLE;
                    x       <= 8'd0;
                    y       <= 8'd0;
                    result  <= 8'd0;
                    a_d     <= 8'd0;
                    b_d     <= 8'd0;
                    mcd_out <= 16'd0;
                end
            endcase
        end
    end

endmodule