module smart_curtain_controller (
    input  wire clk,
    input  wire rst,
    input  wire light,
    input  wire manual,
    output reg  open,
    output reg  close
);

    // Smart curtain control logic:
    // - If manual override is asserted, or it is dark (light = 0), open the curtain.
    // - Otherwise, if it is bright (light = 1), close the curtain.
    // - Reset deasserts both outputs.
    always @(posedge clk or posedge rst) begin
        if (rst) begin
            open  <= 1'b0;
            close <= 1'b0;
        end else begin
            if ((light == 1'b0) || (manual == 1'b1)) begin
                open  <= 1'b1;
                close <= 1'b0;
            end else begin
                open  <= 1'b0;
                close <= 1'b1;
            end
        end
    end

endmodule