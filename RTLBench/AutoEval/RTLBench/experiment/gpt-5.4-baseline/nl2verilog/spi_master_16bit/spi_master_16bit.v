module spi_master_16bit (
    input              clk,
    input              rst,
    input              spi_en,
    input      [15:0]  din,
    output reg         mosi,
    output reg         sclk,
    output reg         cs
);

    // Internal registers
    reg [15:0] shift_reg;
    reg [4:0]  bit_cnt;
    reg        active;
    reg        phase;

    // SPI mode-0 style behavior:
    // - sclk idles low
    // - cs idles high
    // - mosi is updated on falling edge phase
    // - slave is expected to sample on rising edge phase
    always @(posedge clk or posedge rst) begin
        if (rst) begin
            shift_reg <= 16'b0;
            bit_cnt   <= 5'd0;
            active    <= 1'b0;
            phase     <= 1'b0;
            mosi      <= 1'b0;
            sclk      <= 1'b0;
            cs        <= 1'b1;
        end else begin
            if (!active) begin
                sclk <= 1'b0;
                cs   <= 1'b1;
                phase <= 1'b0;

                // Start a new 16-bit SPI transfer when enabled
                if (spi_en) begin
                    active    <= 1'b1;
                    cs        <= 1'b0;
                    shift_reg <= din;
                    bit_cnt   <= 5'd0;
                    phase     <= 1'b0;
                    sclk      <= 1'b0;
                    mosi      <= din[15];
                end
            end else begin
                if (phase == 1'b0) begin
                    // Rising edge phase: present clock high
                    sclk  <= 1'b1;
                    phase <= 1'b1;
                end else begin
                    // Falling edge phase: bring clock low and prepare next bit
                    sclk  <= 1'b0;
                    phase <= 1'b0;

                    if (bit_cnt == 5'd15) begin
                        // Completed transmission of 16 bits
                        active <= 1'b0;
                        cs     <= 1'b1;
                    end else begin
                        bit_cnt   <= bit_cnt + 5'd1;
                        shift_reg <= {shift_reg[14:0], 1'b0};
                        mosi      <= shift_reg[14];
                    end
                end
            end
        end
    end

endmodule