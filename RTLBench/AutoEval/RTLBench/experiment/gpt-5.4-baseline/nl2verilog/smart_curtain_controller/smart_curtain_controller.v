module smart_curtain_controller (
    input  wire clk,
    input  wire rst,
    input  wire light,
    input  wire manual,
    output reg  open,
    output reg  close
);

    // Smart curtain control:
    // - Open the curtain when it is dark (light = 0) or manual override is asserted (manual = 1)
    // - Close the curtain when it is bright (light = 1)
    // Manual override is given priority to keep outputs mutually exclusive.

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            open  <= 1'b0;
            close <= 1'b0;
        end else begin
            if (manual) begin
                open  <= 1'b1;
                close <= 1'b0;
            end else if (!light) begin
                open  <= 1'b1;
                close <= 1'b0;
            end else begin
                open  <= 1'b0;
                close <= 1'b1;
            end
        end
    end

endmodule