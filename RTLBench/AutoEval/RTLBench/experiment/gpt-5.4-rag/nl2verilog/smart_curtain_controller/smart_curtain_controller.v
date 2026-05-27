module smart_curtain_controller (
    input  wire clk,     // System clock
    input  wire rst,     // Active-high reset
    input  wire light,   // Light sensor: 0 = dark, 1 = bright
    input  wire manual,  // Manual switch: 1 = force open
    output reg  open,    // Curtain open control
    output reg  close    // Curtain close control
);

    // Sequential control logic
    // Priority:
    // 1) If reset is asserted, both outputs are deasserted.
    // 2) If manual = 1, curtain opens regardless of light.
    // 3) If light = 0, curtain opens.
    // 4) If light = 1 and manual = 0, curtain closes.
    always @(posedge clk or posedge rst) begin
        if (rst) begin
            open  <= 1'b0;
            close <= 1'b0;
        end
        else begin
            if ((light == 1'b0) || (manual == 1'b1)) begin
                open  <= 1'b1;
                close <= 1'b0;
            end
            else begin
                open  <= 1'b0;
                close <= 1'b1;
            end
        end
    end

endmodule