module spi_master_32bit (
    input  wire        clk,
    input  wire        rst,
    input  wire        spi_en,
    input  wire [31:0] din,
    output reg         mosi,
    output reg         sclk,
    output reg         cs
);

    // Internal registers
    reg [31:0] shift_reg;
    reg [5:0]  bit_cnt;
    reg        busy;
    reg        phase;

    // SPI master logic
    // Mode implemented:
    // - CPOL = 0 : sclk idles low
    // - CPHA = 0 : data is presented before rising edge
    always @(posedge clk or posedge rst) begin
        if (rst) begin
            shift_reg <= 32'b0;
            bit_cnt   <= 6'd0;
            busy      <= 1'b0;
            phase     <= 1'b0;
            mosi      <= 1'b0;
            sclk      <= 1'b0;
            cs        <= 1'b1;
        end else begin
            if (!busy) begin
                // Idle state
                sclk <= 1'b0;
                cs   <= 1'b1;
                phase <= 1'b0;

                // Start transmission when enabled
                if (spi_en) begin
                    busy      <= 1'b1;
                    cs        <= 1'b0;
                    shift_reg <= din;
                    bit_cnt   <= 6'd31;
                    mosi      <= din[31];
                    sclk      <= 1'b0;
                    phase     <= 1'b0;
                end
            end else begin
                // Active transmission:
                // phase = 0 -> drive rising edge
                // phase = 1 -> drive falling edge and shift to next bit
                if (!phase) begin
                    sclk  <= 1'b1;
                    phase <= 1'b1;
                end else begin
                    sclk  <= 1'b0;
                    phase <= 1'b0;

                    if (bit_cnt == 6'd0) begin
                        // Transmission complete after last bit
                        busy <= 1'b0;
                        cs   <= 1'b1;
                        mosi <= 1'b0;
                    end else begin
                        // Shift out next bit
                        shift_reg <= {shift_reg[30:0], 1'b0};
                        bit_cnt   <= bit_cnt - 6'd1;
                        mosi      <= shift_reg[30];
                    end
                end
            end
        end
    end

endmodule