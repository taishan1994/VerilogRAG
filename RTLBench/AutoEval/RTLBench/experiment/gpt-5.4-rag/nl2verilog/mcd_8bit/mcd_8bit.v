module mcd_8bit (
    input              clk,
    input              rst,
    input      [7:0]   a,
    input      [7:0]   b,
    output reg [15:0]  mcd_out
);

    // Internal registers for GCD calculation
    reg [7:0] x;
    reg [7:0] y;

    // Registers to detect input changes
    reg [7:0] a_reg;
    reg [7:0] b_reg;

    // FSM state encoding
    reg [1:0] state;
    localparam ST_IDLE = 2'd0,
               ST_CALC = 2'd1,
               ST_DONE = 2'd2;

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            x       <= 8'd0;
            y       <= 8'd0;
            a_reg   <= 8'd0;
            b_reg   <= 8'd0;
            mcd_out <= 16'd0;
            state   <= ST_IDLE;
        end else begin
            case (state)
                ST_IDLE: begin
                    // Latch inputs and start a new GCD computation
                    x     <= a;
                    y     <= b;
                    a_reg <= a;
                    b_reg <= b;

                    // Handle trivial cases immediately
                    if (a == 8'd0 && b == 8'd0) begin
                        mcd_out <= 16'd0;
                        state   <= ST_DONE;
                    end else if (a == 8'd0) begin
                        mcd_out <= {8'd0, b};
                        state   <= ST_DONE;
                    end else if (b == 8'd0) begin
                        mcd_out <= {8'd0, a};
                        state   <= ST_DONE;
                    end else begin
                        state <= ST_CALC;
                    end
                end

                ST_CALC: begin
                    // Euclidean algorithm using repeated subtraction
                    if (x == 8'd0) begin
                        mcd_out <= {8'd0, y};
                        state   <= ST_DONE;
                    end else if (y == 8'd0) begin
                        mcd_out <= {8'd0, x};
                        state   <= ST_DONE;
                    end else if (x > y) begin
                        x <= x - y;
                    end else if (y > x) begin
                        y <= y - x;
                    end else begin
                        // x == y, GCD found
                        mcd_out <= {8'd0, x};
                        state   <= ST_DONE;
                    end
                end

                ST_DONE: begin
                    // Hold result; restart computation if inputs change
                    if ((a != a_reg) || (b != b_reg)) begin
                        x     <= a;
                        y     <= b;
                        a_reg <= a;
                        b_reg <= b;

                        if (a == 8'd0 && b == 8'd0) begin
                            mcd_out <= 16'd0;
                            state   <= ST_DONE;
                        end else if (a == 8'd0) begin
                            mcd_out <= {8'd0, b};
                            state   <= ST_DONE;
                        end else if (b == 8'd0) begin
                            mcd_out <= {8'd0, a};
                            state   <= ST_DONE;
                        end else begin
                            state <= ST_CALC;
                        end
                    end
                end

                default: begin
                    x       <= 8'd0;
                    y       <= 8'd0;
                    a_reg   <= 8'd0;
                    b_reg   <= 8'd0;
                    mcd_out <= 16'd0;
                    state   <= ST_IDLE;
                end
            endcase
        end
    end

endmodule