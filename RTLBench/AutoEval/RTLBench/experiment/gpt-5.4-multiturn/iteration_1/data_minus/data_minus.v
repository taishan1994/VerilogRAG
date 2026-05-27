module data_minus (
    input            clk,
    input            rst,
    input      [7:0] a,
    input      [7:0] b,
    output reg [7:0] c
);

    // One-cycle delayed input registers.
    // This avoids sampling races in simulation and makes the output update
    // synchronously from stable, previously captured input values.
    reg [7:0] a_d;
    reg [7:0] b_d;

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            a_d <= 8'b0;
            b_d <= 8'b0;
            c   <= 8'b0;
        end else begin
            // Compute the absolute difference from the previously
            // registered inputs.
            if (a_d > b_d)
                c <= a_d - b_d;
            else
                c <= b_d - a_d;

            // Capture new inputs for use on the next clock cycle.
            a_d <= a;
            b_d <= b;
        end
    end

endmodule