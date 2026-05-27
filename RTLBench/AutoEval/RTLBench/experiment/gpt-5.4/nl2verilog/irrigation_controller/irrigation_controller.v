module irrigation_controller #(
    parameter integer CLK_FREQ_HZ = 1
)(
    input  wire clk,
    input  wire rst,
    input  wire moisture,
    input  wire manual,
    output reg  irrigate
);

    // Irrigation duration = 10 seconds
    localparam integer IRRIGATION_CYCLES = 10 * CLK_FREQ_HZ;

    // 32-bit counter is sufficient for most practical clock frequencies
    reg [31:0] timer_count;

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            irrigate   <= 1'b0;
            timer_count <= 32'd0;
        end else begin
            // If currently irrigating, continue until timer expires
            if (irrigate) begin
                if (timer_count != 32'd0) begin
                    timer_count <= timer_count - 32'd1;
                    irrigate    <= 1'b1;
                end else begin
                    timer_count <= 32'd0;
                    irrigate    <= 1'b0;
                end
            end
            // Start irrigation when soil is dry or manual switch is asserted
            else if ((moisture == 1'b0) || (manual == 1'b1)) begin
                irrigate <= 1'b1;

                if (IRRIGATION_CYCLES > 1)
                    timer_count <= IRRIGATION_CYCLES - 1;
                else
                    timer_count <= 32'd0;
            end
            else begin
                irrigate   <= 1'b0;
                timer_count <= 32'd0;
            end
        end
    end

endmodule