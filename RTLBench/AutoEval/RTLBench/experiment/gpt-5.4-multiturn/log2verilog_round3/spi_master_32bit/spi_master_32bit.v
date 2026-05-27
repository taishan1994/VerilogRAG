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
    reg [5:0]  bit_counter;  // Counts remaining bits: 31 down to 0
    reg        busy;
    reg        phase;

    // SPI Mode 0 implementation:
    //   CPOL = 0 -> SCLK idles low
    //   CPHA = 0 -> MOSI is valid before the rising edge of SCLK
    //
    // Operation:
    //   - When spi_en is asserted in idle state, a 32-bit transfer starts.
    //   - The MSB (din[31]) is presented first on MOSI.
    //   - phase = 0 : generate rising edge of SCLK
    //   - phase = 1 : generate falling edge of SCLK, then shift to next bit
    always @(posedge clk or posedge rst) begin
        if (rst) begin
            shift_reg    <= 32'b0;
            bit_counter  <= 6'd0;
            busy         <= 1'b0;
            phase        <= 1'b0;
            mosi         <= 1'b0;
            sclk         <= 1'b0;
            cs           <= 1'b1;
        end else begin
            if (!busy) begin
                // Idle state
                shift_reg   <= shift_reg;
                bit_counter <= bit_counter;
                busy        <= 1'b0;
                phase       <= 1'b0;
                sclk        <= 1'b0;
                cs          <= 1'b1;
                mosi        <= 1'b0;

                // Start a new transfer
                if (spi_en) begin
                    busy        <= 1'b1;
                    cs          <= 1'b0;
                    sclk        <= 1'b0;
                    phase       <= 1'b0;
                    shift_reg   <= din;
                    bit_counter <= 6'd31;
                    mosi        <= din[31];
                end
            end else begin
                // Active transfer
                if (!phase) begin
                    // Rising edge: slave samples MOSI here in Mode 0
                    sclk  <= 1'b1;
                    phase <= 1'b1;
                end else begin
                    // Falling edge: prepare next bit
                    sclk  <= 1'b0;
                    phase <= 1'b0;

                    if (bit_counter == 6'd0) begin
                        // Last bit has completed
                        busy        <= 1'b0;
                        cs          <= 1'b1;
                        mosi        <= 1'b0;
                        bit_counter <= 6'd0;
                    end else begin
                        // Shift left and present next MSB
                        shift_reg   <= {shift_reg[30:0], 1'b0};
                        bit_counter <= bit_counter - 6'd1;
                        mosi        <= shift_reg[30];
                    end
                end
            end
        end
    end

endmodule