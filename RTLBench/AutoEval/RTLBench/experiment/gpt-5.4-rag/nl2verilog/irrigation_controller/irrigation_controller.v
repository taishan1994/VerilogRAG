module irrigation_controller (
    input  wire clk,
    input  wire rst,
    input  wire moisture,
    input  wire manual,
    output reg  irrigate
);

    //--------------------------------------------------------------------------
    // Parameters
    // CLK_FREQ_HZ should be set to the input clock frequency in Hz.
    // Irrigation duration = 10 seconds.
    //--------------------------------------------------------------------------
    parameter integer CLK_FREQ_HZ       = 50000000;
    parameter integer IRRIGATE_TIME_SEC = 10;
    parameter integer COUNT_MAX         = CLK_FREQ_HZ * IRRIGATE_TIME_SEC;

    //--------------------------------------------------------------------------
    // Function to calculate counter width
    //--------------------------------------------------------------------------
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

    localparam integer COUNTER_WIDTH = (COUNT_MAX > 1) ? clog2(COUNT_MAX) : 1;

    //--------------------------------------------------------------------------
    // Internal registers
    //--------------------------------------------------------------------------
    reg [COUNTER_WIDTH-1:0] counter;
    wire start_request;

    assign start_request = (~moisture) | manual;

    //--------------------------------------------------------------------------
    // Irrigation control logic
    // Starts irrigation for 10 seconds when:
    //   1) moisture = 0, or
    //   2) manual = 1
    //--------------------------------------------------------------------------
    always @(posedge clk or posedge rst) begin
        if (rst) begin
            irrigate <= 1'b0;
            counter  <= {COUNTER_WIDTH{1'b0}};
        end else begin
            if (!irrigate) begin
                // Idle state: wait for a start request
                if (start_request) begin
                    irrigate <= 1'b1;
                    counter  <= {COUNTER_WIDTH{1'b0}};
                end
            end else begin
                // Active irrigation state: keep irrigating for 10 seconds
                if (counter == COUNT_MAX - 1) begin
                    irrigate <= 1'b0;
                    counter  <= {COUNTER_WIDTH{1'b0}};
                end else begin
                    irrigate <= 1'b1;
                    counter  <= counter + {{(COUNTER_WIDTH-1){1'b0}}, 1'b1};
                end
            end
        end
    end

endmodule