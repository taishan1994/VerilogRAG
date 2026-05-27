module spi_master_32bit (
    input         clk,      // System clock
    input         rst,      // Active-high reset
    input         spi_en,   // Start transmission pulse
    input  [31:0] din,      // 32-bit parallel data input
    output reg    mosi,     // SPI master-out serial-data
    output reg    sclk,     // SPI serial clock
    output reg    cs        // SPI chip select, active low
);

    // Internal registers
    reg [31:0] shift_reg;
    reg [5:0]  bit_count;       // Counts 32 transmitted bits
    reg        active;          // Transfer in progress
    reg        last_bit_sent;   // Indicates the final bit has been clocked out
    reg        spi_en_d;        // Delayed version of spi_en for edge detect

    wire start_pulse;

    // Detect rising edge of spi_en
    assign start_pulse = spi_en & ~spi_en_d;

    // SPI mode-0 style behavior:
    // - sclk idles low
    // - data is updated on falling edge
    // - first bit is presented before first rising edge
    always @(posedge clk or posedge rst) begin
        if (rst) begin
            shift_reg      <= 32'b0;
            bit_count      <= 6'd0;
            active         <= 1'b0;
            last_bit_sent  <= 1'b0;
            spi_en_d       <= 1'b0;
            mosi           <= 1'b0;
            sclk           <= 1'b0;
            cs             <= 1'b1;
        end else begin
            // Register spi_en for edge detection
            spi_en_d <= spi_en;

            if (!active) begin
                // Idle state
                sclk          <= 1'b0;
                cs            <= 1'b1;
                last_bit_sent <= 1'b0;
                bit_count     <= 6'd0;

                // Start a new 32-bit transfer on spi_en rising edge
                if (start_pulse) begin
                    active    <= 1'b1;
                    cs        <= 1'b0;
                    sclk      <= 1'b0;
                    shift_reg <= din;
                    mosi      <= din[31];   // Transmit MSB first
                end else begin
                    active <= 1'b0;
                    mosi   <= 1'b0;
                end
            end else begin
                // Active transfer state:
                // Toggle SCLK every clock cycle while active.
                if (sclk == 1'b0) begin
                    // Rising edge of SCLK: current MOSI bit is considered transmitted
                    sclk <= 1'b1;

                    if (bit_count == 6'd31) begin
                        last_bit_sent <= 1'b1;
                    end else begin
                        bit_count <= bit_count + 1'b1;
                    end
                end else begin
                    // Falling edge of SCLK: prepare the next data bit
                    sclk <= 1'b0;

                    if (last_bit_sent) begin
                        // Transfer complete after returning clock low
                        active         <= 1'b0;
                        cs             <= 1'b1;
                        mosi           <= 1'b0;
                        last_bit_sent  <= 1'b0;
                    end else begin
                        // Shift left and present next bit on MOSI
                        shift_reg <= {shift_reg[30:0], 1'b0};
                        mosi      <= shift_reg[30];
                    end
                end
            end
        end
    end

endmodule