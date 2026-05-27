module washing_machine_controller (
    input  wire       clk,
    input  wire       rst,
    input  wire       start,
    input  wire [1:0] mode,
    output reg        wash,
    output reg        rinse,
    output reg        spin
);

    // State encoding
    localparam [1:0] IDLE  = 2'b00;
    localparam [1:0] WASH  = 2'b01;
    localparam [1:0] RINSE = 2'b10;
    localparam [1:0] SPIN  = 2'b11;

    // Mode encoding
    localparam [1:0] MODE_QUICK    = 2'b00;
    localparam [1:0] MODE_STANDARD = 2'b01;
    localparam [1:0] MODE_STRONG   = 2'b10;

    reg [1:0] state;
    reg [4:0] counter;
    reg [4:0] phase_time;

    // Determine the duration of each phase based on the selected mode
    always @(*) begin
        case (state)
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

            default: phase_time = 5'd0;
        endcase
    end

    // Sequential state and counter update
    always @(posedge clk or posedge rst) begin
        if (rst) begin
            state   <= IDLE;
            counter <= 5'd0;
        end else begin
            case (state)
                IDLE: begin
                    counter <= 5'd0;
                    if (start) begin
                        state <= WASH;
                    end
                end

                WASH: begin
                    if (counter >= (phase_time - 1'b1)) begin
                        state   <= RINSE;
                        counter <= 5'd0;
                    end else begin
                        counter <= counter + 1'b1;
                    end
                end

                RINSE: begin
                    if (counter >= (phase_time - 1'b1)) begin
                        state   <= SPIN;
                        counter <= 5'd0;
                    end else begin
                        counter <= counter + 1'b1;
                    end
                end

                SPIN: begin
                    if (counter >= (phase_time - 1'b1)) begin
                        state   <= IDLE;
                        counter <= 5'd0;
                    end else begin
                        counter <= counter + 1'b1;
                    end
                end

                default: begin
                    state   <= IDLE;
                    counter <= 5'd0;
                end
            endcase
        end
    end

    // Output logic
    always @(*) begin
        wash  = 1'b0;
        rinse = 1'b0;
        spin  = 1'b0;

        case (state)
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