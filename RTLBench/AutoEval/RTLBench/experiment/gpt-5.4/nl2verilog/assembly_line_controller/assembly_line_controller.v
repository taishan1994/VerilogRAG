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
    parameter IDLE  = 2'b00;
    parameter RUN   = 2'b01;
    parameter FAULT = 2'b10;

    reg [1:0] state;
    reg [1:0] next_state;

    // State register with asynchronous reset
    always @(posedge clk or posedge rst) begin
        if (rst) begin
            state <= IDLE;
        end else begin
            state <= next_state;
        end
    end

    // Next-state logic
    always @(*) begin
        case (state)
            IDLE: begin
                // Start the assembly line only when start is asserted
                // and the sensor indicates a valid start condition.
                if (start && sensor)
                    next_state = RUN;
                else
                    next_state = IDLE;
            end

            RUN: begin
                // Normal stop when start is deasserted.
                // Abnormal condition: sensor drops low while running.
                if (!start)
                    next_state = IDLE;
                else if (!sensor)
                    next_state = FAULT;
                else
                    next_state = RUN;
            end

            FAULT: begin
                // Stay in fault state until reset.
                next_state = FAULT;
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

            RUN: begin
                motor = 1'b1;
                belt  = 1'b1;
                stop  = 1'b0;
            end

            FAULT: begin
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