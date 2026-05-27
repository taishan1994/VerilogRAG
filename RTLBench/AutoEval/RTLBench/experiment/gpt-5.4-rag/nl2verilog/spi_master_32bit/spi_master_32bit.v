module spi_master_32bit
#(
  parameter integer CLKS_PER_HALF_BIT = 2  // Number of clk cycles for each half SPI clock period
)
(
  input              clk,     // System clock
  input              rst,     // Active-high reset
  input              spi_en,  // Start transmission pulse
  input      [31:0]  din,     // 32-bit parallel data input
  output reg         mosi,    // SPI MOSI output
  output reg         sclk,    // SPI serial clock
  output reg         cs       // SPI chip select, active low
);

  // --------------------------------------------------------------------------
  // Local parameters
  // --------------------------------------------------------------------------
  localparam [1:0] ST_IDLE  = 2'b00;
  localparam [1:0] ST_TRANS = 2'b01;

  // --------------------------------------------------------------------------
  // Function: ceil(log2(value))
  // --------------------------------------------------------------------------
  function integer clog2;
    input integer value;
    integer i;
    begin
      clog2 = 0;
      for (i = value - 1; i > 0; i = i >> 1)
        clog2 = clog2 + 1;
    end
  endfunction

  // --------------------------------------------------------------------------
  // Registers
  // --------------------------------------------------------------------------
  reg [1:0]  state;
  reg [31:0] shift_reg;
  reg [5:0]  bit_count;   // Counts remaining bits: 32 down to 1
  reg [clog2(CLKS_PER_HALF_BIT)-1:0] clk_count;

  // --------------------------------------------------------------------------
  // SPI master transmit logic
  // SPI mode-0 style behavior:
  //   - sclk idles low
  //   - MOSI changes on falling edge
  //   - Data is valid around rising edge
  // --------------------------------------------------------------------------
  always @(posedge clk or posedge rst) begin
    if (rst) begin
      state     <= ST_IDLE;
      shift_reg <= 32'd0;
      bit_count <= 6'd0;
      clk_count <= {clog2(CLKS_PER_HALF_BIT){1'b0}};
      mosi      <= 1'b0;
      sclk      <= 1'b0;
      cs        <= 1'b1;
    end else begin
      case (state)
        // --------------------------------------------------------------------
        // Idle state
        // --------------------------------------------------------------------
        ST_IDLE: begin
          sclk      <= 1'b0;
          cs        <= 1'b1;
          clk_count <= {clog2(CLKS_PER_HALF_BIT){1'b0}};
          bit_count <= 6'd0;

          if (spi_en) begin
            state     <= ST_TRANS;
            cs        <= 1'b0;
            sclk      <= 1'b0;
            shift_reg <= din;
            bit_count <= 6'd32;
            mosi      <= din[31];  // Transmit MSB first
          end
        end

        // --------------------------------------------------------------------
        // Transfer state
        // --------------------------------------------------------------------
        ST_TRANS: begin
          if (clk_count == CLKS_PER_HALF_BIT - 1) begin
            clk_count <= {clog2(CLKS_PER_HALF_BIT){1'b0}};

            // Toggle SPI clock
            if (sclk == 1'b0) begin
              // Rising edge: receiver samples current MOSI bit
              sclk <= 1'b1;
            end else begin
              // Falling edge: prepare next bit or finish transfer
              sclk <= 1'b0;

              if (bit_count > 6'd1) begin
                shift_reg <= {shift_reg[30:0], 1'b0};
                mosi      <= shift_reg[30];
                bit_count <= bit_count - 6'd1;
              end else begin
                // Last bit has already been presented and sampled
                state     <= ST_IDLE;
                cs        <= 1'b1;
                mosi      <= 1'b0;
                bit_count <= 6'd0;
              end
            end
          end else begin
            clk_count <= clk_count + 1'b1;
          end
        end

        // --------------------------------------------------------------------
        // Default recovery
        // --------------------------------------------------------------------
        default: begin
          state     <= ST_IDLE;
          shift_reg <= 32'd0;
          bit_count <= 6'd0;
          clk_count <= {clog2(CLKS_PER_HALF_BIT){1'b0}};
          mosi      <= 1'b0;
          sclk      <= 1'b0;
          cs        <= 1'b1;
        end
      endcase
    end
  end

endmodule