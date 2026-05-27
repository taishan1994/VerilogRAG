module irrigation_controller (
    input  wire clk,
    input  wire rst,
    input  wire moisture,
    input  wire manual,
    output reg  irrigate
);

    // Clock frequency in Hz.
    // Set this parameter to match the actual input clock frequency.
    parameter integer CLK_HZ = 1;

    // Irrigation duration in seconds.
    parameter integer IRRIGATION_TIME_S = 10;

    // Total number of clock cycles for the irrigation period.
    localparam integer IRRIGATION_CYCLES = CLK_HZ * IRRIGATION_TIME_S;

    // ------------------------------------------------------------------------
    // Function: clog2
    // Returns the number of bits required to represent the input value.
    // ------------------------------------------------------------------------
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

    localparam integer COUNTER_WIDTH = (IRRIGATION_CYCLES <= 1) ? 1 : clog2(IRRIGATION_CYCLES);

    reg [COUNTER_WIDTH-1:0] counter;
    wire start_request;

    // Start irrigation when soil is dry (moisture=0) or manual switch is asserted.
    assign start_request = (~moisture) | manual;

    // ------------------------------------------------------------------------
    // Irrigation control logic
    // - Starts irrigation for 10 seconds upon a start request.
    // - If a new request occurs while already irrigating, the timer reloads.
    // - Reset clears the output and counter.
    // ------------------------------------------------------------------------
    always @(posedge clk or posedge rst) begin
        if (rst) begin
            irrigate <= 1'b0;
            counter  <= {COUNTER_WIDTH{1'b0}};
        end else begin
            if (start_request) begin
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
                    counter <= counter - 1'b1;
                end
            end else begin
                irrigate <= 1'b0;
                counter  <= {COUNTER_WIDTH{1'b0}};
            end
        end
    end

endmodule