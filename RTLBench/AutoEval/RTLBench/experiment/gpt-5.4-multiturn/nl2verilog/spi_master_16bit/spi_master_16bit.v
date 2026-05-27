module spi_master_16bit (
    input              clk,
    input              rst,
    input              spi_en,
    input      [15:0]  din,
    output reg         mosi,
    output reg         sclk,
    output reg         cs
);

    reg [15:0] shift_reg;
    reg [4:0]  bit_cnt;
    reg        active;

    // SPI mode-0 style behavior:
    // - sclk idles low
    // - mosi changes on falling edge of sclk
    // - data is presented before rising edge of sclk
    // - cs is active low during transmission

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            mosi     <= 1'b0;
            sclk     <= 1'b0;
            cs       <= 1'b1;
            shift_reg <= 16'b0;
            bit_cnt  <= 5'd0;
            active   <= 1'b0;
        end else begin
            if (!active) begin
                sclk <= 1'b0;
                cs   <= 1'b1;

                if (spi_en) begin
                    active    <= 1'b1;
                    cs        <= 1'b0;
                    sclk      <= 1'b0;
                    shift_reg <= din;
                    bit_cnt   <= 5'd16;
                    mosi      <= din[15];
                end
            end else begin
                // Toggle SPI clock while active
                sclk <= ~sclk;

                if (sclk == 1'b1) begin
                    // Current clock is high; next state will be falling edge.
                    // Shift to the next bit on the falling edge.
                    if (bit_cnt == 5'd1) begin
                        active   <= 1'b0;
                        cs       <= 1'b1;
                        sclk     <= 1'b0;
                        bit_cnt  <= 5'd0;
                        shift_reg <= 16'b0;
                        mosi     <= 1'b0;
                    end else begin
                        bit_cnt   <= bit_cnt - 5'd1;
                        shift_reg <= {shift_reg[14:0], 1'b0};
                        mosi      <= shift_reg[14];
                    end
                end
            end
        end
    end

endmodule