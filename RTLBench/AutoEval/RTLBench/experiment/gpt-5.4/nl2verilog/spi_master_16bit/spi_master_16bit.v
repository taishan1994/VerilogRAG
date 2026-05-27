module spi_master_16bit (
    input  wire        clk,     // System clock
    input  wire        rst,     // Asynchronous active-high reset
    input  wire        spi_en,  // Transmission enable/start
    input  wire [15:0] din,     // 16-bit parallel data input
    output reg         mosi,    // SPI master-out serial-data
    output reg         sclk,    // SPI serial clock
    output reg         cs       // SPI chip select, active-low
);

    // State encoding
    localparam [2:0]
        ST_IDLE       = 3'd0,
        ST_LOAD       = 3'd1,
        ST_SHIFT_HIGH = 3'd2,
        ST_SHIFT_LOW  = 3'd3,
        ST_DONE       = 3'd4;

    reg [2:0]  state;
    reg [15:0] shift_reg;
    reg [4:0]  bit_cnt;

    // SPI mode implemented here:
    // - CPOL = 0 : SCLK idles low
    // - CPHA = 0 : MOSI updates while SCLK is low, slave samples on rising edge
    // Data is transmitted MSB first.
    always @(posedge clk or posedge rst) begin
        if (rst) begin
            state     <= ST_IDLE;
            shift_reg <= 16'd0;
            bit_cnt   <= 5'd0;
            mosi      <= 1'b0;
            sclk      <= 1'b0;
            cs        <= 1'b1;
        end else begin
            case (state)
                ST_IDLE: begin
                    cs   <= 1'b1;
                    sclk <= 1'b0;
                    mosi <= 1'b0;

                    if (spi_en) begin
                        state <= ST_LOAD;
                    end else begin
                        state <= ST_IDLE;
                    end
                end

                ST_LOAD: begin
                    // Latch input data and present the first bit on MOSI
                    cs        <= 1'b0;
                    sclk      <= 1'b0;
                    shift_reg <= din;
                    bit_cnt   <= 5'd15;
                    mosi      <= din[15];
                    state     <= ST_SHIFT_HIGH;
                end

                ST_SHIFT_HIGH: begin
                    // Rising edge of SPI clock: slave samples MOSI here
                    cs    <= 1'b0;
                    sclk  <= 1'b1;
                    state <= ST_SHIFT_LOW;
                end

                ST_SHIFT_LOW: begin
                    // Bring clock low and prepare next bit
                    cs   <= 1'b0;
                    sclk <= 1'b0;

                    if (bit_cnt == 5'd0) begin
                        state <= ST_DONE;
                    end else begin
                        shift_reg <= {shift_reg[14:0], 1'b0};
                        bit_cnt   <= bit_cnt - 1'b1;
                        mosi      <= shift_reg[14];
                        state     <= ST_SHIFT_HIGH;
                    end
                end

                ST_DONE: begin
                    // End of transfer
                    cs    <= 1'b1;
                    sclk  <= 1'b0;
                    mosi  <= 1'b0;
                    state <= ST_IDLE;
                end

                default: begin
                    state     <= ST_IDLE;
                    shift_reg <= 16'd0;
                    bit_cnt   <= 5'd0;
                    mosi      <= 1'b0;
                    sclk      <= 1'b0;
                    cs        <= 1'b1;
                end
            endcase
        end
    end

endmodule