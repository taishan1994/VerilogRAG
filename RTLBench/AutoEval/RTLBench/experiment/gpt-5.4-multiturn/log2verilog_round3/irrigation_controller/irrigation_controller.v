module irrigation_controller (
    input  wire clk,
    input  wire rst,
    input  wire moisture,
    input  wire manual,
    output reg  irrigate
);

    // Clock frequency in Hz.
    // Set this parameter to the real system clock frequency.
    parameter integer CLK_HZ = 1;

    // Irrigation duration in seconds.
    parameter integer IRRIGATION_TIME_S = 10;

    // Total irrigation time in clock cycles.
    localparam integer IRRIGATION_CYCLES = CLK_HZ * IRRIGATION_TIME_S;

    // --------------------------------------------------------------------
    // Function: clog2
    // Returns the number of bits required to represent the given value.
    // --------------------------------------------------------------------
    function integer clog2;
        input integer value;
        integer temp;
        begin
            temp = value - 1;
            clog2 = 0;
            while (temp > 0) begin
                temp = temp >> 1;
                clog2 = clog2 + 1;
            end
        end
    endfunction

    localparam integer COUNTER_WIDTH =
        (IRRIGATION_CYCLES <= 1) ? 1 : clog2(IRRIGATION_CYCLES);

    reg  [COUNTER_WIDTH-1:0] counter;
    reg                      request_d;

    wire request_level;
    wire start_pulse;

    // A request is active when soil is dry or the manual switch is pressed.
    assign request_level = (~moisture) | manual;

    // Start only on a new request event.
    // This prevents continuous retriggering while moisture remains 0
    // or while manual stays asserted.
    assign start_pulse = request_level & ~request_d;

    // --------------------------------------------------------------------
    // Irrigation controller
    // - On a new request, irrigation turns on for 10 seconds.
    // - If another new request arrives during irrigation, the timer reloads.
    // - Reset clears all state.
    // --------------------------------------------------------------------
    always @(posedge clk or posedge rst) begin
        if (rst) begin
            irrigate  <= 1'b0;
            counter   <= {COUNTER_WIDTH{1'b0}};
            request_d <= 1'b0;
        end else begin
            // Register previous request level for edge detection.
            request_d <= request_level;

            if (start_pulse) begin
                irrigate <= 1'b1;

                if (IRRIGATION_CYCLES <= 1) begin
                    counter <= {COUNTER_WIDTH{1'b0}};
                end else begin
                    counter <= IRRIGATION_CYCLES - 1;
                end
            end else if (irrigate) begin
                if (counter == {COUNTER_WIDTH{1'b0}}) begin
                    irrigate <= 1'b0;
                    counter  <= {COUNTER_WIDTH{1'b0}};
                end else begin
                    counter  <= counter - 1'b1;
                end
            end else begin
                irrigate <= 1'b0;
                counter  <= {COUNTER_WIDTH{1'b0}};
            end
        end
    end

endmodule