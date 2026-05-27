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
    parameter IDLE    = 2'b00;
    parameter RUNNING = 2'b01;
    parameter ABNORMAL= 2'b10;

    reg [1:0] state;
    reg [1:0] next_state;

    // State register with synchronous reset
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
                // Start the assembly line when commanded and sensor is active
                if (start && sensor)
                    next_state = RUNNING;
                else
                    next_state = IDLE;
            end

            RUNNING: begin
                // If sensor goes low during operation, treat it as abnormal
                if (!sensor)
                    next_state = ABNORMAL;
                else if (!start)
                    next_state = IDLE;
                else
                    next_state = RUNNING;
            end

            ABNORMAL: begin
                // Remain stopped until start is released, then return to idle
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