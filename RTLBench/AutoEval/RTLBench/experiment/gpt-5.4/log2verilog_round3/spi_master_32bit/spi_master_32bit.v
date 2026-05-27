module spi_master_32bit (
    input         clk,      // System clock
    input         rst,      // Active-high reset
    input         spi_en,   // Start transmission pulse
    input  [31:0] din,      // 32-bit parallel data input
    output reg    mosi,     // SPI master-out serial data
    output reg    sclk,     // SPI serial clock
    output reg    cs        // SPI chip select, active low
);

    // Internal registers
    reg [31:0] shift_reg;       // Shift register for transmit data
    reg [5:0]  bit_counter;     // Number of bits already launched on MOSI (0 to 31)
    reg        active;          // High while a transfer is in progress
    reg        spi_en_d;        // Delayed spi_en for rising-edge detection

    wire start_pulse;

    // Detect a rising edge on spi_en
    assign start_pulse = spi_en & ~spi_en_d;

    // SPI mode-0 style behavior:
    // - SCLK idles low
    // - MOSI is valid before each rising edge of SCLK
    // - Data shifts on the falling edge of SCLK
    always @(posedge clk or posedge rst) begin
        if (rst) begin
            shift_reg   <= 32'b0;
            bit_counter <= 6'd0;
            active      <= 1'b0;
            spi_en_d    <= 1'b0;
            mosi        <= 1'b0;
            sclk        <= 1'b0;
            cs          <= 1'b1;
        end else begin
            // Register input for edge detection
            spi_en_d <= spi_en;

            if (!active) begin
                // Idle state
                sclk        <= 1'b0;
                cs          <= 1'b1;
                bit_counter <= 6'd0;
                mosi        <= 1'b0;

                // Start a new transfer on spi_en rising edge
                if (start_pulse) begin
                    active      <= 1'b1;
                    cs          <= 1'b0;
                    sclk        <= 1'b0;
                    shift_reg   <= din;
                    bit_counter <= 6'd0;
                    mosi        <= din[31];   // Present MSB before first SCLK rising edge
                end
            end else begin
                // Active transfer:
                // Toggle SCLK every system clock while transfer is active.
                if (sclk == 1'b0) begin
                    // Rising edge: current MOSI bit is transmitted/sampled by slave
                    sclk <= 1'b1;
                end else begin
                    // Falling edge: either prepare next bit or finish transfer
                    sclk <= 1'b0;

                    if (bit_counter == 6'd31) begin
                        // All 32 bits have been transmitted
                        active      <= 1'b0;
                        cs          <= 1'b1;
                        mosi        <= 1'b0;
                        bit_counter <= 6'd0;
                    end else begin
                        // Shift left and present next bit
                        shift_reg   <= {shift_reg[30:0], 1'b0};
                        bit_counter <= bit_counter + 1'b1;
                        mosi        <= shift_reg[30];
                        cs          <= 1'b0;
                    end
                end
            end
        end
    end

endmodule