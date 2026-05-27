module auto_door_controller (
    input  wire clk,
    input  wire rst,
    input  wire sensor,
    output wire open,
    output wire close
);

    // The original requirement specifies "5s" open time, but the clock
    // frequency is not provided. For deterministic RTL behavior in simulation,
    // the open duration is modeled as 5 clock cycles after the sensor is
    // released. While sensor stays high, the door remains open.
    parameter integer OPEN_CYCLES = 5;

    // Simple 2-state controller
    localparam STATE_CLOSED = 1'b0;
    localparam STATE_OPEN   = 1'b1;

    reg        state;
    reg [31:0] counter;

    // Output mapping
    assign open  = (state == STATE_OPEN);
    assign close = (state == STATE_CLOSED);

    // Door control:
    // - Reset puts the door in CLOSED state.
    // - If sensor=1 while closed, the door opens immediately.
    // - While sensor=1, the door stays open and the timer is cleared.
    // - After sensor returns to 0, the door stays open for OPEN_CYCLES clocks.
    // - Then the door closes automatically.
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
                    if (sensor) begin
                        // Keep door open while presence is detected
                        counter <= 32'd0;
                    end else begin
                        // Count the hold-open time after sensor is released
                        if (counter >= (OPEN_CYCLES - 1)) begin
                            state   <= STATE_CLOSED;
                            counter <= 32'd0;
                        end else begin
                            counter <= counter + 32'd1;
                        end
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