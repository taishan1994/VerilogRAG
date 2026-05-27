module spi_master_8bit (
    input        clk,
    input        rst,
    input        spi_en,
    input  [7:0] din,
    output reg   mosi,
    output reg   sclk,
    output reg   cs
);

    reg [7:0] shift_reg;
    reg [2:0] bit_cnt;
    reg       busy;

    // SPI mode-0 style behavior:
    // - sclk idles low
    // - cs idles high
    // - data changes on falling edge of sclk
    // - first bit is presented before the first rising edge
    always @(posedge clk or posedge rst) begin
        if (rst) begin
            shift_reg <= 8'b00000000;
            bit_cnt   <= 3'b000;
            busy      <= 1'b0;
            mosi      <= 1'b0;
            sclk      <= 1'b0;
            cs        <= 1'b1;
        end else begin
            if (!busy) begin
                sclk <= 1'b0;
                cs   <= 1'b1;

                // Start a new 8-bit SPI transfer
                if (spi_en) begin
                    busy      <= 1'b1;
                    cs        <= 1'b0;
                    sclk      <= 1'b0;
                    shift_reg <= din;
                    bit_cnt   <= 3'b000;
                    mosi      <= din[7];
                end
            end else begin
                // Generate SPI clock and shift data
                if (sclk == 1'b0) begin
                    // Rising edge: transmitted bit is considered valid here
                    sclk <= 1'b1;
                end else begin
                    // Falling edge: prepare next bit
                    sclk <= 1'b0;

                    if (bit_cnt == 3'd7) begin
                        // Transfer complete after 8 bits
                        busy <= 1'b0;
                        cs   <= 1'b1;
                        mosi <= 1'b0;
                    end else begin
                        bit_cnt   <= bit_cnt + 3'd1;
                        shift_reg <= {shift_reg[6:0], 1'b0};
                        mosi      <= shift_reg[6];
                    end
                end
            end
        end
    end

endmodule