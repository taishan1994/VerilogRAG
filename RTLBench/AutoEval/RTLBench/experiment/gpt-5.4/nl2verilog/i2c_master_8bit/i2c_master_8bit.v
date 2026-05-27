module i2c_master_8bit (
    input  wire       clk,
    input  wire       rst,
    input  wire       start,
    input  wire [7:0] din,
    output reg        sda,
    output reg        scl
);

    // ------------------------------------------------------------------------
    // Simple 8-bit I2C master transmitter
    // - Generates START condition
    // - Sends 8 bits of din, MSB first
    // - Generates STOP condition
    // - No ACK sampling is implemented because SDA is defined as output only
    // - SDA/SCL are driven directly as standard outputs
    // ------------------------------------------------------------------------

    localparam [2:0]
        ST_IDLE       = 3'd0,
        ST_START      = 3'd1,
        ST_SCL_LOW    = 3'd2,
        ST_SCL_HIGH   = 3'd3,
        ST_STOP_1     = 3'd4,
        ST_STOP_2     = 3'd5;

    reg [2:0] state;
    reg [7:0] shift_reg;
    reg [2:0] bit_cnt;

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            state     <= ST_IDLE;
            shift_reg <= 8'd0;
            bit_cnt   <= 3'd0;
            sda       <= 1'b1;
            scl       <= 1'b1;
        end else begin
            case (state)
                ST_IDLE: begin
                    // Bus idle condition: SDA and SCL high
                    sda <= 1'b1;
                    scl <= 1'b1;

                    if (start) begin
                        shift_reg <= din;
                        bit_cnt   <= 3'd7;
                        state     <= ST_START;
                    end
                end

                ST_START: begin
                    // START condition: SDA goes low while SCL is high
                    sda   <= 1'b0;
                    scl   <= 1'b1;
                    state <= ST_SCL_LOW;
                end

                ST_SCL_LOW: begin
                    // Drive SCL low and place current data bit on SDA
                    scl <= 1'b0;
                    sda <= shift_reg[bit_cnt];
                    state <= ST_SCL_HIGH;
                end

                ST_SCL_HIGH: begin
                    // Raise SCL to clock out the current bit
                    scl <= 1'b1;

                    if (bit_cnt == 3'd0) begin
                        state <= ST_STOP_1;
                    end else begin
                        bit_cnt <= bit_cnt - 3'd1;
                        state   <= ST_SCL_LOW;
                    end
                end

                ST_STOP_1: begin
                    // Prepare STOP: pull SCL low and keep SDA low
                    scl   <= 1'b0;
                    sda   <= 1'b0;
                    state <= ST_STOP_2;
                end

                ST_STOP_2: begin
                    // STOP condition: SDA goes high while SCL is high
                    scl   <= 1'b1;
                    sda   <= 1'b1;
                    state <= ST_IDLE;
                end

                default: begin
                    state <= ST_IDLE;
                    sda   <= 1'b1;
                    scl   <= 1'b1;
                end
            endcase
        end
    end

endmodule