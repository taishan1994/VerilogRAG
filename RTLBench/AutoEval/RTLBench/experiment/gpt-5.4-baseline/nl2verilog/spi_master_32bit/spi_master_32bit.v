module spi_master_32bit (
    input              clk,
    input              rst,
    input              spi_en,
    input      [31:0]  din,
    output reg         mosi,
    output reg         sclk,
    output reg         cs
);

    // Internal registers
    reg [31:0] shift_reg;
    reg [5:0]  bit_cnt;
    reg        active;
    reg        spi_en_d;

    // SPI mode:
    // - CPOL = 0 : SCLK idles low
    // - CPHA = 0 : MOSI changes on falling edge, data is stable before rising edge
    // Data is transmitted MSB first.

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            shift_reg <= 32'b0;
            bit_cnt   <= 6'd0;
            active    <= 1'b0;
            spi_en_d  <= 1'b0;
            mosi      <= 1'b0;
            sclk      <= 1'b0;
            cs        <= 1'b1;
        end else begin
            // Register spi_en for rising-edge detection
            spi_en_d <= spi_en;

            if (!active) begin
                // Idle state
                sclk <= 1'b0;
                cs   <= 1'b1;

                // Start transfer on rising edge of spi_en
                if (spi_en && !spi_en_d) begin
                    active    <= 1'b1;
                    cs        <= 1'b0;
                    sclk      <= 1'b0;
                    shift_reg <= din;
                    bit_cnt   <= 6'd0;
                    mosi      <= din[31];
                end else begin
                    mosi <= 1'b0;
                end
            end else begin
                // Active transfer: toggle SCLK every system clock
                sclk <= ~sclk;
                cs   <= 1'b0;

                if (sclk == 1'b1) begin
                    // Falling edge of SPI clock:
                    // advance to next bit after current bit has been clocked out
                    if (bit_cnt == 6'd31) begin
                        active <= 1'b0;
                        cs     <= 1'b1;
                        sclk   <= 1'b0;
                        mosi   <= 1'b0;
                    end else begin
                        bit_cnt   <= bit_cnt + 6'd1;
                        shift_reg <= {shift_reg[30:0], 1'b0};
                        mosi      <= shift_reg[30];
                    end
                end
            end
        end
    end

endmodule