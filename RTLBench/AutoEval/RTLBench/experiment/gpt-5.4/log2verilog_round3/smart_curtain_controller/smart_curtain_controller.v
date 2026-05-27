module smart_curtain_controller (
    input  wire clk,
    input  wire rst,
    input  wire light,
    input  wire manual,
    output reg  open,
    output reg  close
);

    // Smart curtain control
    // Priority:
    // 1) If manual switch is asserted, curtain opens.
    // 2) If light is low, curtain opens.
    // 3) If light is high, curtain closes.
    // Reset drives outputs inactive.

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            open  <= 1'b0;
            close <= 1'b0;
        end else begin
            if (manual || !light) begin
                open  <= 1'b1;
                close <= 1'b0;
            end else begin
                open  <= 1'b0;
                close <= 1'b1;
            end
        end
    end

endmodule