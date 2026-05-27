module spi_master_8bit #(
    parameter integer CLK_DIV = 4  // Number of clk cycles per SPI half-period
)(
    input  wire       clk,
    input  wire       rst,
    input  wire       spi_en,
    input  wire [7:0] din,
    output reg        mosi,
    output reg        sclk,
    output reg        cs
);

    reg [7:0] shift_reg;
    reg [4:0] half_cnt;   // Counts 16 half-cycles for 8 SPI clock cycles
    reg [15:0] div_cnt;   // Clock divider counter
    reg        busy;

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            mosi     <= 1'b0;
            sclk     <= 1'b0;
            cs       <= 1'b1;
            shift_reg <= 8'b0;
            half_cnt <= 5'd0;
            div_cnt  <= 16'd0;
            busy     <= 1'b0;
        end else begin
            if (!busy) begin
                // Idle state
                sclk <= 1'b0;
                cs   <= 1'b1;
                mosi <= 1'b0;
                div_cnt  <= 16'd0;
                half_cnt <= 5'd0;

                // Start transmission when enabled
                if (spi_en) begin
                    busy      <= 1'b1;
                    cs        <= 1'b0;
                    sclk      <= 1'b0;
                    shift_reg <= din;
                    mosi      <= din[7];  // MSB first
                    div_cnt   <= 16'd0;
                    half_cnt  <= 5'd0;
                end
            end else begin
                // Active SPI transfer
                if (div_cnt == (CLK_DIV - 1)) begin
                    div_cnt <= 16'd0;

                    // Generate SPI clock
                    sclk <= ~sclk;

                    // On falling edge, prepare next data bit
                    // Final falling edge ends the transfer, so do not shift then
                    if ((sclk == 1'b1) && (half_cnt < 5'd15)) begin
                        shift_reg <= {shift_reg[6:0], 1'b0};
                        mosi      <= shift_reg[6];
                    end

                    // End transfer after 16 half-cycles (8 full SPI clocks)
                    if (half_cnt == 5'd15) begin
                        busy     <= 1'b0;
                        cs       <= 1'b1;
                        sclk     <= 1'b0;
                        mosi     <= 1'b0;
                        half_cnt <= 5'd0;
                    end else begin
                        half_cnt <= half_cnt + 1'b1;
                    end
                end else begin
                    div_cnt <= div_cnt + 1'b1;
                end
            end
        end
    end

endmodule