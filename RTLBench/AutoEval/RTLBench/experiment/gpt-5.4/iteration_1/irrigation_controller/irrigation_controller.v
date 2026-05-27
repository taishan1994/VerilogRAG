module irrigation_controller #(
    parameter integer CLK_FREQ_HZ = 1
)(
    input  wire clk,
    input  wire rst,
    input  wire moisture,
    input  wire manual,
    output reg  irrigate
);

    // Irrigation duration is 10 seconds.
    // In simulation, CLK_FREQ_HZ may be set to a small value for convenience.
    localparam integer IRRIGATION_CYCLES = (10 * CLK_FREQ_HZ);

    // Counter for remaining irrigation cycles.
    reg [31:0] timer_count;

    // Previous request state for edge detection.
    // This prevents continuous re-triggering when moisture stays low.
    reg request_d;

    wire irrigate_request;
    wire start_pulse;

    assign irrigate_request = (~moisture) | manual;
    assign start_pulse      = irrigate_request & (~request_d);

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            irrigate   <= 1'b0;
            timer_count <= 32'd0;
            request_d  <= 1'b0;
        end else begin
            // Register the current request for edge detection on the next clock.
            request_d <= irrigate_request;

            // Start irrigation only on a new request event.
            if (start_pulse) begin
                irrigate <= 1'b1;

                if (IRRIGATION_CYCLES > 1)
                    timer_count <= IRRIGATION_CYCLES - 1;
                else
                    timer_count <= 32'd0;
            end
            // If irrigation is active, keep it on until the timer expires.
            else if (irrigate) begin
                if (timer_count != 32'd0) begin
                    timer_count <= timer_count - 32'd1;
                    irrigate    <= 1'b1;
                end else begin
                    timer_count <= 32'd0;
                    irrigate    <= 1'b0;
                end
            end
            // Idle state.
            else begin
                timer_count <= 32'd0;
                irrigate    <= 1'b0;
            end
        end
    end

endmodule