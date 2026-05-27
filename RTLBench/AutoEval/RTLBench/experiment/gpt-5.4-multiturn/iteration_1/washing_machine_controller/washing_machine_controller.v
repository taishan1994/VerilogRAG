module washing_machine_controller (
    input  wire       clk,
    input  wire       rst,
    input  wire       start,
    input  wire [1:0] mode,
    output reg        wash,
    output reg        rinse,
    output reg        spin
);

    //==========================================================
    // Washing machine controller
    // Modes:
    //   2'b00 : quick
    //   2'b01 : standard
    //   2'b10 : strong
    //   2'b11 : reserved, treated as standard
    //
    // Sequence:
    //   IDLE -> WASH -> RINSE -> SPIN -> IDLE
    //==========================================================

    // State encoding
    localparam [1:0] IDLE  = 2'b00;
    localparam [1:0] WASH  = 2'b01;
    localparam [1:0] RINSE = 2'b10;
    localparam [1:0] SPIN  = 2'b11;

    // Mode encoding
    localparam [1:0] MODE_QUICK    = 2'b00;
    localparam [1:0] MODE_STANDARD = 2'b01;
    localparam [1:0] MODE_STRONG   = 2'b10;

    // Internal registers
    // current_state name is kept for simulation/testbench visibility
    reg [1:0] current_state;
    reg [4:0] counter;
    reg [4:0] phase_time;

    //==========================================================
    // Combinational logic: phase duration by current state/mode
    //==========================================================
    always @(*) begin
        phase_time = 5'd0;

        case (current_state)
            WASH: begin
                case (mode)
                    MODE_QUICK:    phase_time = 5'd4;
                    MODE_STANDARD: phase_time = 5'd8;
                    MODE_STRONG:   phase_time = 5'd12;
                    default:       phase_time = 5'd8;
                endcase
            end

            RINSE: begin
                case (mode)
                    MODE_QUICK:    phase_time = 5'd3;
                    MODE_STANDARD: phase_time = 5'd5;
                    MODE_STRONG:   phase_time = 5'd7;
                    default:       phase_time = 5'd5;
                endcase
            end

            SPIN: begin
                case (mode)
                    MODE_QUICK:    phase_time = 5'd2;
                    MODE_STANDARD: phase_time = 5'd4;
                    MODE_STRONG:   phase_time = 5'd6;
                    default:       phase_time = 5'd4;
                endcase
            end

            default: begin
                phase_time = 5'd0;
            end
        endcase
    end

    //==========================================================
    // Sequential logic: state transition and phase counter
    //==========================================================
    always @(posedge clk or posedge rst) begin
        if (rst) begin
            current_state <= IDLE;
            counter       <= 5'd0;
        end else begin
            case (current_state)
                IDLE: begin
                    counter <= 5'd0;
                    if (start) begin
                        current_state <= WASH;
                    end
                end

                WASH: begin
                    if (counter >= (phase_time - 5'd1)) begin
                        current_state <= RINSE;
                        counter       <= 5'd0;
                    end else begin
                        counter       <= counter + 5'd1;
                    end
                end

                RINSE: begin
                    if (counter >= (phase_time - 5'd1)) begin
                        current_state <= SPIN;
                        counter       <= 5'd0;
                    end else begin
                        counter       <= counter + 5'd1;
                    end
                end

                SPIN: begin
                    if (counter >= (phase_time - 5'd1)) begin
                        current_state <= IDLE;
                        counter       <= 5'd0;
                    end else begin
                        counter       <= counter + 5'd1;
                    end
                end

                default: begin
                    current_state <= IDLE;
                    counter       <= 5'd0;
                end
            endcase
        end
    end

    //==========================================================
    // Output logic: one-hot phase indication
    //==========================================================
    always @(*) begin
        wash  = 1'b0;
        rinse = 1'b0;
        spin  = 1'b0;

        case (current_state)
            WASH:  wash  = 1'b1;
            RINSE: rinse = 1'b1;
            SPIN:  spin  = 1'b1;
            default: begin
                wash  = 1'b0;
                rinse = 1'b0;
                spin  = 1'b0;
            end
        endcase
    end

endmodule