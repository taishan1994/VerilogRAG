module assembly_line_controller (
    input  wire clk,
    input  wire rst,
    input  wire sensor,
    input  wire start,
    output reg  motor,
    output reg  belt,
    output reg  stop
);

    // State encoding
    localparam [1:0]
        IDLE     = 2'b00,
        RUNNING  = 2'b01,
        ABNORMAL = 2'b10;

    reg [1:0] state, next_state;

    // State register
    always @(posedge clk or posedge rst) begin
        if (rst)
            state <= IDLE;
        else
            state <= next_state;
    end

    // Next-state logic
    always @(*) begin
        next_state = state;

        case (state)
            IDLE: begin
                // Start the assembly line when start is requested and sensor is active
                if (start && sensor)
                    next_state = RUNNING;
                else
                    next_state = IDLE;
            end

            RUNNING: begin
                // If sensor indicates an abnormal condition while running, stop the line
                if (!sensor)
                    next_state = ABNORMAL;
                // If start is removed, return to idle
                else if (!start)
                    next_state = IDLE;
                else
                    next_state = RUNNING;
            end

            ABNORMAL: begin
                // Remain in abnormal state until start is released
                if (!start)
                    next_state = IDLE;
                else
                    next_state = ABNORMAL;
            end

            default: begin
                next_state = IDLE;
            end
        endcase
    end

    // Output logic
    always @(*) begin
        // Default outputs
        motor = 1'b0;
        belt  = 1'b0;
        stop  = 1'b0;

        case (state)
            IDLE: begin
                motor = 1'b0;
                belt  = 1'b0;
                stop  = 1'b0;
            end

            RUNNING: begin
                motor = 1'b1;
                belt  = 1'b1;
                stop  = 1'b0;
            end

            ABNORMAL: begin
                motor = 1'b0;
                belt  = 1'b0;
                stop  = 1'b1;
            end

            default: begin
                motor = 1'b0;
                belt  = 1'b0;
                stop  = 1'b0;
            end
        endcase
    end

endmodule