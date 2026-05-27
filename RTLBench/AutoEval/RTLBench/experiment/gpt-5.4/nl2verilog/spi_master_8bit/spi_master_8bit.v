module spi_master_8bit (
    input  wire       clk,
    input  wire       rst,
    input  wire       spi_en,
    input  wire [7:0] din,
    output reg        mosi,
    output reg        sclk,
    output reg        cs
);

    // State encoding
    localparam IDLE     = 1'b0;
    localparam TRANSFER = 1'b1;

    reg        state;
    reg [7:0]  shift_reg;
    reg [2:0]  bit_cnt;

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            state     <= IDLE;
            shift_reg <= 8'b0;
            bit_cnt   <= 3'b0;
            mosi      <= 1'b0;
            sclk      <= 1'b0;
            cs        <= 1'b1;
        end else begin
            case (state)
                IDLE: begin
                    // Default idle SPI signals
                    cs   <= 1'b1;
                    sclk <= 1'b0;
                    mosi <= 1'b0;
                    bit_cnt <= 3'b0;

                    // Start a new 8-bit transmission when enabled
                    if (spi_en) begin
                        state     <= TRANSFER;
                        cs        <= 1'b0;
                        sclk      <= 1'b0;
                        shift_reg <= din;
                        bit_cnt   <= 3'b0;
                        mosi      <= din[7];   // Transmit MSB first
                    end
                end

                TRANSFER: begin
                    // Toggle SPI clock while transferring
                    sclk <= ~sclk;

                    if (sclk == 1'b0) begin
                        // Rising edge phase:
                        // data is already stable on MOSI
                    end else begin
                        // Falling edge phase:
                        // advance to next bit or finish transfer
                        if (bit_cnt == 3'd7) begin
                            state     <= IDLE;
                            cs        <= 1'b1;
                            sclk      <= 1'b0;
                            mosi      <= 1'b0;
                            shift_reg <= 8'b0;
                            bit_cnt   <= 3'b0;
                        end else begin
                            bit_cnt   <= bit_cnt + 3'd1;
                            shift_reg <= {shift_reg[6:0], 1'b0};
                            mosi      <= shift_reg[6];
                        end
                    end
                end

                default: begin
                    state     <= IDLE;
                    shift_reg <= 8'b0;
                    bit_cnt   <= 3'b0;
                    mosi      <= 1'b0;
                    sclk      <= 1'b0;
                    cs        <= 1'b1;
                end
            endcase
        end
    end

endmodule