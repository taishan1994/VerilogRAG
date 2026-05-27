module uart_tx_32bit (
    input            clk,
    input            rst,
    input            tx_en,
    input  [31:0]    din,
    output reg       tx
);

    // Parameter to control baud timing:
    // Each UART bit is held for CLKS_PER_BIT clock cycles.
    parameter CLKS_PER_BIT = 1;

    // State encoding
    localparam STATE_IDLE  = 2'd0;
    localparam STATE_START = 2'd1;
    localparam STATE_DATA  = 2'd2;
    localparam STATE_STOP  = 2'd3;

    reg [1:0]  state;
    reg [31:0] shift_reg;
    reg [5:0]  bit_index;
    reg [31:0] clk_count;

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            state     <= STATE_IDLE;
            shift_reg <= 32'd0;
            bit_index <= 6'd0;
            clk_count <= 32'd0;
            tx        <= 1'b1; // UART idle level
        end else begin
            case (state)
                STATE_IDLE: begin
                    tx        <= 1'b1; // idle high
                    clk_count <= 32'd0;
                    bit_index <= 6'd0;

                    if (tx_en) begin
                        shift_reg <= din;
                        state     <= STATE_START;
                    end
                end

                STATE_START: begin
                    tx <= 1'b0; // start bit

                    if (clk_count == (CLKS_PER_BIT - 1)) begin
                        clk_count <= 32'd0;
                        state     <= STATE_DATA;
                    end else begin
                        clk_count <= clk_count + 1'b1;
                    end
                end

                STATE_DATA: begin
                    tx <= shift_reg[0]; // LSB first

                    if (clk_count == (CLKS_PER_BIT - 1)) begin
                        clk_count <= 32'd0;
                        shift_reg <= {1'b0, shift_reg[31:1]};

                        if (bit_index == 6'd31) begin
                            bit_index <= 6'd0;
                            state     <= STATE_STOP;
                        end else begin
                            bit_index <= bit_index + 1'b1;
                        end
                    end else begin
                        clk_count <= clk_count + 1'b1;
                    end
                end

                STATE_STOP: begin
                    tx <= 1'b1; // stop bit

                    if (clk_count == (CLKS_PER_BIT - 1)) begin
                        clk_count <= 32'd0;
                        state     <= STATE_IDLE;
                    end else begin
                        clk_count <= clk_count + 1'b1;
                    end
                end

                default: begin
                    state     <= STATE_IDLE;
                    shift_reg <= 32'd0;
                    bit_index <= 6'd0;
                    clk_count <= 32'd0;
                    tx        <= 1'b1;
                end
            endcase
        end
    end

endmodule