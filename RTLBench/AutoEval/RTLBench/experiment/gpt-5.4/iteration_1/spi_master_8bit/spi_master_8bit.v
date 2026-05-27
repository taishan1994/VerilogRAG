module spi_master_8bit (
    input  wire       clk,
    input  wire       rst,
    input  wire       spi_en,
    input  wire [7:0] din,
    output reg        mosi,
    output reg        sclk,
    output reg        cs
);

    // Simple 8-bit SPI master
    // - CPOL = 0: SCLK idles low
    // - Data is sent MSB first on MOSI
    // - CS is active low during the 8-bit transfer
    //
    // A transfer starts only on a rising edge of spi_en so that a long
    // spi_en pulse does not accidentally retrigger multiple transmissions.

    localparam IDLE     = 1'b0;
    localparam TRANSFER = 1'b1;

    reg        state;
    reg [7:0]  shift_reg;
    reg [2:0]  bit_cnt;
    reg        phase;
    reg        spi_en_d;

    wire start_pulse;

    assign start_pulse = spi_en & ~spi_en_d;

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            state     <= IDLE;
            shift_reg <= 8'b0000_0000;
            bit_cnt   <= 3'b000;
            phase     <= 1'b0;
            spi_en_d  <= 1'b0;
            mosi      <= 1'b0;
            sclk      <= 1'b0;
            cs        <= 1'b1;
        end else begin
            // Register spi_en for rising-edge detection
            spi_en_d <= spi_en;

            case (state)
                IDLE: begin
                    // Idle outputs
                    cs        <= 1'b1;
                    sclk      <= 1'b0;
                    mosi      <= 1'b0;
                    shift_reg <= shift_reg;
                    bit_cnt   <= 3'b000;
                    phase     <= 1'b0;

                    // Start a new transfer on spi_en rising edge
                    if (start_pulse) begin
                        state     <= TRANSFER;
                        cs        <= 1'b0;
                        sclk      <= 1'b0;
                        shift_reg <= din;
                        bit_cnt   <= 3'b000;
                        phase     <= 1'b0;
                        mosi      <= din[7];
                    end
                end

                TRANSFER: begin
                    // Two system clocks per SPI bit:
                    // phase=0 -> drive SCLK high
                    // phase=1 -> drive SCLK low and advance/finish
                    if (phase == 1'b0) begin
                        sclk  <= 1'b1;
                        phase <= 1'b1;
                        cs    <= 1'b0;
                    end else begin
                        sclk  <= 1'b0;
                        phase <= 1'b0;
                        cs    <= 1'b0;

                        // One bit completed on the falling edge phase
                        if (bit_cnt == 3'd7) begin
                            // Transfer complete: return to idle outputs
                            state     <= IDLE;
                            cs        <= 1'b1;
                            sclk      <= 1'b0;
                            mosi      <= 1'b0;
                            shift_reg <= 8'b0000_0000;
                            bit_cnt   <= 3'b000;
                            phase     <= 1'b0;
                        end else begin
                            bit_cnt   <= bit_cnt + 3'd1;
                            shift_reg <= {shift_reg[6:0], 1'b0};
                            mosi      <= shift_reg[6];
                        end
                    end
                end

                default: begin
                    state     <= IDLE;
                    shift_reg <= 8'b0000_0000;
                    bit_cnt   <= 3'b000;
                    phase     <= 1'b0;
                    mosi      <= 1'b0;
                    sclk      <= 1'b0;
                    cs        <= 1'b1;
                end
            endcase
        end
    end

endmodule