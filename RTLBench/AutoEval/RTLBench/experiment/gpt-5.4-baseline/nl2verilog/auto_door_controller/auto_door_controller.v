module auto_door_controller (
    input  wire clk,
    input  wire rst,
    input  wire sensor,
    output reg  open,
    output reg  close
);

    // Clock frequency in Hz. Adjust this parameter to match the input clock.
    parameter integer CLK_FREQ_HZ  = 1000000;
    parameter integer OPEN_TIME_SEC = 5;
    parameter integer OPEN_CYCLES   = CLK_FREQ_HZ * OPEN_TIME_SEC;

    // Door state encoding
    localparam IDLE_STATE = 1'b0;
    localparam OPEN_STATE = 1'b1;

    reg        state;
    reg [31:0] timer_cnt;

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            state     <= IDLE_STATE;
            timer_cnt <= 32'd0;
            open      <= 1'b0;
            close     <= 1'b1;
        end else begin
            case (state)
                IDLE_STATE: begin
                    open  <= 1'b0;
                    close <= 1'b1;

                    if (sensor) begin
                        state     <= OPEN_STATE;
                        timer_cnt <= OPEN_CYCLES - 1;
                        open      <= 1'b1;
                        close     <= 1'b0;
                    end
                end

                OPEN_STATE: begin
                    open  <= 1'b1;
                    close <= 1'b0;

                    // If sensor remains active or is triggered again,
                    // refresh the open timer.
                    if (sensor) begin
                        timer_cnt <= OPEN_CYCLES - 1;
                    end else if (timer_cnt > 0) begin
                        timer_cnt <= timer_cnt - 1;
                    end else begin
                        state     <= IDLE_STATE;
                        open      <= 1'b0;
                        close     <= 1'b1;
                        timer_cnt <= 32'd0;
                    end
                end

                default: begin
                    state     <= IDLE_STATE;
                    timer_cnt <= 32'd0;
                    open      <= 1'b0;
                    close     <= 1'b1;
                end
            endcase
        end
    end

endmodule