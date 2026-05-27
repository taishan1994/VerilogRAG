module spi_master_16bit (
    input  wire        clk,     // System clock
    input  wire        rst,     // Asynchronous active-high reset
    input  wire        spi_en,  // Start pulse for a 16-bit SPI transfer
    input  wire [15:0] din,     // Parallel transmit data
    output reg         mosi,    // SPI master-out serial data
    output reg         sclk,    // SPI serial clock
    output reg         cs       // SPI chip select, active-low
);

    // Simple SPI master:
    // - CPOL = 0 : SCLK idles low
    // - CPHA = 0 : MOSI is valid before rising edge of SCLK
    // - MSB first transmission
    //
    // Timing model:
    //   * When spi_en is asserted in IDLE, CS goes low immediately on the next clk edge
    //     and the first MOSI bit is presented.
    //   * Each SPI bit uses two clk cycles:
    //       phase 0 -> drive SCLK high  (slave samples MOSI)
    //       phase 1 -> drive SCLK low   (prepare next bit or finish)
    //   * After the 16th bit, outputs return directly to idle.

    localparam ST_IDLE     = 1'b0;
    localparam ST_TRANSFER = 1'b1;

    reg        state;
    reg        phase;          // 0: raise SCLK, 1: lower SCLK / advance data
    reg [15:0] shift_reg;      // Transmit shift register
    reg [4:0]  bit_cnt;        // Counts remaining bit index: 15 down to 0

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            state     <= ST_IDLE;
            phase     <= 1'b0;
            shift_reg <= 16'd0;
            bit_cnt   <= 5'd0;
            mosi      <= 1'b0;
            sclk      <= 1'b0;
            cs        <= 1'b1;
        end else begin
            case (state)
                ST_IDLE: begin
                    // Idle bus state
                    cs    <= 1'b1;
                    sclk  <= 1'b0;
                    mosi  <= 1'b0;
                    phase <= 1'b0;

                    if (spi_en) begin
                        // Start transfer immediately
                        state     <= ST_TRANSFER;
                        cs        <= 1'b0;
                        sclk      <= 1'b0;
                        shift_reg <= din;
                        bit_cnt   <= 5'd15;
                        mosi      <= din[15];
                        phase     <= 1'b0;
                    end
                end

                ST_TRANSFER: begin
                    cs <= 1'b0;

                    if (phase == 1'b0) begin
                        // Rising edge phase: slave samples current MOSI bit
                        sclk  <= 1'b1;
                        phase <= 1'b1;
                    end else begin
                        // Falling edge phase: either load next bit or finish transfer
                        sclk  <= 1'b0;
                        phase <= 1'b0;

                        if (bit_cnt == 5'd0) begin
                            // Last bit already sampled on previous rising edge
                            state <= ST_IDLE;
                            cs    <= 1'b1;
                            mosi  <= 1'b0;
                        end else begin
                            // Shift to next bit and present it while SCLK is low
                            shift_reg <= {shift_reg[14:0], 1'b0};
                            bit_cnt   <= bit_cnt - 1'b1;
                            mosi      <= shift_reg[14];
                        end
                    end
                end

                default: begin
                    state     <= ST_IDLE;
                    phase     <= 1'b0;
                    shift_reg <= 16'd0;
                    bit_cnt   <= 5'd0;
                    mosi      <= 1'b0;
                    sclk      <= 1'b0;
                    cs        <= 1'b1;
                end
            endcase
        end
    end

endmodule