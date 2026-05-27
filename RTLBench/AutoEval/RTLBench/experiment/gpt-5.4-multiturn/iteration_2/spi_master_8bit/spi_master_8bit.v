module spi_master_8bit (
    input        clk,
    input        rst,
    input        spi_en,
    input  [7:0] din,
    output reg   mosi,
    output reg   sclk,
    output reg   cs
);

    // Internal control/state registers
    reg        busy;
    reg [7:0]  shift_reg;
    reg [3:0]  bit_cnt;
    reg        spi_en_d;

    // SPI master behavior implemented similar to Mode-0:
    //   - SCLK idles low
    //   - MOSI is updated on SCLK falling phase
    //   - Data is stable before SCLK rising phase
    //
    // A transfer starts only on the rising edge of spi_en.
    // This prevents repeated retransmissions when spi_en stays high
    // for multiple clk cycles.

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            mosi      <= 1'b0;
            sclk      <= 1'b0;
            cs        <= 1'b1;
            busy      <= 1'b0;
            shift_reg <= 8'b0;
            bit_cnt   <= 4'd0;
            spi_en_d  <= 1'b0;
        end else begin
            // Register previous spi_en for rising-edge detection
            spi_en_d <= spi_en;

            if (!busy) begin
                // Idle outputs
                sclk <= 1'b0;
                cs   <= 1'b1;
                mosi <= 1'b0;

                // Start transfer only on spi_en rising edge
                if (spi_en && !spi_en_d) begin
                    busy      <= 1'b1;
                    cs        <= 1'b0;
                    sclk      <= 1'b0;
                    shift_reg <= din;
                    bit_cnt   <= 4'd8;
                    mosi      <= din[7];
                end
            end else begin
                // Generate SPI clock while transfer is active
                if (sclk == 1'b0) begin
                    // Rising phase: current MOSI bit is presented to slave
                    sclk <= 1'b1;
                end else begin
                    // Falling phase: prepare next bit or finish transfer
                    sclk <= 1'b0;

                    if (bit_cnt > 4'd1) begin
                        shift_reg <= {shift_reg[6:0], 1'b0};
                        mosi      <= shift_reg[6];
                        bit_cnt   <= bit_cnt - 4'd1;
                    end else begin
                        // Last bit completed
                        busy      <= 1'b0;
                        cs        <= 1'b1;
                        sclk      <= 1'b0;
                        mosi      <= 1'b0;
                        bit_cnt   <= 4'd0;
                    end
                end
            end
        end
    end

endmodule