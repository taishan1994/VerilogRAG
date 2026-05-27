module auto_door_controller (
    input  wire clk,
    input  wire rst,
    input  wire sensor,
    output wire open,
    output wire close
);

    // The requirement says the door opens for 5 seconds when sensor=1.
    // Since the input clock frequency is not specified, this RTL models
    // "5 seconds" as 5 clock cycles.
    parameter integer OPEN_CYCLES = 5;

    // Two-state controller
    localparam STATE_CLOSED = 1'b0;
    localparam STATE_OPEN   = 1'b1;

    reg        state;
    reg [31:0] counter;
    reg        sensor_dly;

    wire sensor_rise;

    // Detect a new sensor event only on the rising edge.
    // This prevents the door from re-triggering continuously while
    // sensor remains high.
    assign sensor_rise = sensor & ~sensor_dly;

    // Outputs are mutually exclusive
    assign open  = (state == STATE_OPEN);
    assign close = (state == STATE_CLOSED);

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            state      <= STATE_CLOSED;
            counter    <= 32'd0;
            sensor_dly <= 1'b0;
        end else begin
            // Register sensor for edge detection
            sensor_dly <= sensor;

            case (state)
                STATE_CLOSED: begin
                    counter <= 32'd0;

                    // Start one open interval on a new sensor trigger
                    if (sensor_rise) begin
                        state   <= STATE_OPEN;
                        counter <= 32'd0;
                    end
                end

                STATE_OPEN: begin
                    // Keep door open for exactly OPEN_CYCLES clocks
                    if (counter == (OPEN_CYCLES - 1)) begin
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