module auto_door_controller (
    input  wire clk,
    input  wire rst,
    input  wire sensor,
    output wire open,
    output wire close
);

    // Clock frequency in Hz.
    // Adjust this parameter to match the actual input clock frequency.
    parameter integer CLK_FREQ_HZ  = 50000000;
    parameter integer OPEN_TIME_SEC = 5;

    // Number of clock cycles corresponding to 5 seconds.
    localparam integer OPEN_CYCLES = CLK_FREQ_HZ * OPEN_TIME_SEC;

    // State encoding
    localparam STATE_CLOSED = 1'b0;
    localparam STATE_OPEN   = 1'b1;

    reg        state;
    reg [31:0] counter;

    // Output logic:
    // open  = 1 while door is in open state
    // close = 1 while door is in closed state
    assign open  = (state == STATE_OPEN);
    assign close = (state == STATE_CLOSED);

    // Door control state machine
    always @(posedge clk or posedge rst) begin
        if (rst) begin
            state   <= STATE_CLOSED;
            counter <= 32'd0;
        end else begin
            case (state)
                STATE_CLOSED: begin
                    counter <= 32'd0;
                    if (sensor) begin
                        state   <= STATE_OPEN;
                        counter <= 32'd0;
                    end
                end

                STATE_OPEN: begin
                    if (counter >= OPEN_CYCLES - 1) begin
                        state   <= STATE_CLOSED;
                        counter <= 32'd0;
                    end else begin
                        counter <= counter + 32'd1;
                    end
                end

                default: begin
                    state   <= STATE_CLOSED;
                    counter <= 32'd0;
                end
            endcase
        end
    end

endmodule