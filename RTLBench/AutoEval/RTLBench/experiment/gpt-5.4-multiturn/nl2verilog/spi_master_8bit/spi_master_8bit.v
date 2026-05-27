module spi_master_8bit (
    input        clk,
    input        rst,
    input        spi_en,
    input  [7:0] din,
    output reg   mosi,
    output reg   sclk,
    output reg   cs
);

    // Internal registers
    reg        busy;
    reg [7:0]  shift_reg;
    reg [3:0]  bit_cnt;

    // SPI mode-0 style behavior:
    // - sclk idle low
    // - data changes on falling edge of sclk
    // - slave samples on rising edge of sclk
    always @(posedge clk or posedge rst) begin
        if (rst) begin
            mosi      <= 1'b0;
            sclk      <= 1'b0;
            cs        <= 1'b1;
            busy      <= 1'b0;
            shift_reg <= 8'b0;
            bit_cnt   <= 4'd0;
        end else begin
            if (!busy) begin
                sclk <= 1'b0;
                cs   <= 1'b1;

                // Start a new 8-bit transfer
                if (spi_en) begin
                    busy      <= 1'b1;
                    cs        <= 1'b0;
                    sclk      <= 1'b0;
                    shift_reg <= din;
                    bit_cnt   <= 4'd8;
                    mosi      <= din[7];
                end
            end else begin
                // While busy, toggle SPI clock each system clock cycle
                if (sclk == 1'b0) begin
                    // Rising edge: current MOSI bit is presented/sampled
                    sclk <= 1'b1;
                end else begin
                    // Falling edge: prepare next bit
                    sclk <= 1'b0;

                    if (bit_cnt > 4'd1) begin
                        shift_reg <= {shift_reg[6:0], 1'b0};
                        mosi      <= shift_reg[6];
                        bit_cnt   <= bit_cnt - 4'd1;
                    end else begin
                        // Transfer complete after 8 bits
                        busy      <= 1'b0;
                        cs        <= 1'b1;
                        mosi      <= 1'b0;
                        bit_cnt   <= 4'd0;
                    end
                end
            end
        end
    end

endmodule