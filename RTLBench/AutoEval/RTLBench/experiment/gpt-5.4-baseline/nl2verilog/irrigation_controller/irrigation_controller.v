module irrigation_controller (
    input  wire clk,
    input  wire rst,
    input  wire moisture,
    input  wire manual,
    output reg  irrigate
);

    // ------------------------------------------------------------------------
    // Adjustable clock frequency parameter.
    // Set CLK_FREQ_HZ to the input clock frequency in Hertz so that
    // 10 seconds of irrigation is generated accurately.
    // ------------------------------------------------------------------------
    parameter integer CLK_FREQ_HZ = 1_000_000;

    localparam integer IRRIGATE_TIME_SEC = 10;
    localparam integer TIMER_CYCLES     = CLK_FREQ_HZ * IRRIGATE_TIME_SEC;

    // ------------------------------------------------------------------------
    // Verilog-2001 compatible clog2 function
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
            if (clog2 == 0)
                clog2 = 1;
        end
    endfunction

    localparam integer COUNTER_WIDTH = clog2(TIMER_CYCLES + 1);

    reg [COUNTER_WIDTH-1:0] timer_cnt;
    wire start_request;

    // Start irrigation when soil is dry (moisture = 0) or manual override is active
    assign start_request = (~moisture) | manual;

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            timer_cnt <= {COUNTER_WIDTH{1'b0}};
            irrigate <= 1'b0;
        end else begin
            if (irrigate) begin
                // Irrigation is active: count down until 10 seconds elapse
                if (timer_cnt > 1) begin
                    timer_cnt <= timer_cnt - {{(COUNTER_WIDTH-1){1'b0}}, 1'b1};
                    irrigate <= 1'b1;
                end else begin
                    timer_cnt <= {COUNTER_WIDTH{1'b0}};
                    irrigate <= 1'b0;
                end
            end else begin
                // Irrigation is idle: start a new 10-second cycle on request
                if (start_request) begin
                    timer_cnt <= TIMER_CYCLES[COUNTER_WIDTH-1:0];
                    irrigate <= 1'b1;
                end else begin
                    timer_cnt <= {COUNTER_WIDTH{1'b0}};
                    irrigate <= 1'b0;
                end
            end
        end
    end

endmodule