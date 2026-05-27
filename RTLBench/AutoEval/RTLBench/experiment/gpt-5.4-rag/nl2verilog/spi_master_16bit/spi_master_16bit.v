module spi_master_16bit (
    input  wire        clk,      // System clock
    input  wire        rst,      // Asynchronous active-high reset
    input  wire        spi_en,   // Transmission enable/start
    input  wire [15:0] din,      // 16-bit parallel data input
    output reg         mosi,     // SPI Master-Out Serial-Data
    output reg         sclk,     // SPI serial clock
    output reg         cs        // SPI chip select (active-low during transfer)
);

    // State encoding
    localparam [1:0] ST_IDLE     = 2'b00;
    localparam [1:0] ST_CLK_HIGH = 2'b01;
    localparam [1:0] ST_CLK_LOW  = 2'b10;

    reg [1:0]  state;
    reg [15:0] shift_reg;
    reg [4:0]  bit_cnt;

    // SPI master state machine
    always @(posedge clk or posedge rst) begin
        if (rst) begin
            state     <= ST_IDLE;
            shift_reg <= 16'b0;
            bit_cnt   <= 5'd0;
            mosi      <= 1'b0;
            sclk      <= 1'b0;
            cs        <= 1'b1;
        end else begin
            case (state)
                ST_IDLE: begin
                    // Idle bus condition
                    sclk <= 1'b0;
                    cs   <= 1'b1;
                    mosi <= 1'b0;

                    // Start a new 16-bit SPI transfer when enabled
                    if (spi_en) begin
                        shift_reg <= din;
                        bit_cnt   <= 5'd15;
                        cs        <= 1'b0;
                        sclk      <= 1'b0;
                        mosi      <= din[15];   // Transmit MSB first
                        state     <= ST_CLK_HIGH;
                    end
                end

                ST_CLK_HIGH: begin
                    // Drive SPI clock high
                    sclk  <= 1'b1;
                    state <= ST_CLK_LOW;
                end

                ST_CLK_LOW: begin
                    // Drive SPI clock low and prepare next bit
                    sclk <= 1'b0;

                    if (bit_cnt == 5'd0) begin
                        // Transfer complete after 16 bits
                        cs    <= 1'b1;
                        mosi  <= 1'b0;
                        state <= ST_IDLE;
                    end else begin
                        bit_cnt <= bit_cnt - 5'd1;
                        mosi    <= shift_reg[bit_cnt - 1'b1];
                        state   <= ST_CLK_HIGH;
                    end
                end

                default: begin
                    state <= ST_IDLE;
                    mosi  <= 1'b0;
                    sclk  <= 1'b0;
                    cs    <= 1'b1;
                end
            endcase
        end
    end

endmodule