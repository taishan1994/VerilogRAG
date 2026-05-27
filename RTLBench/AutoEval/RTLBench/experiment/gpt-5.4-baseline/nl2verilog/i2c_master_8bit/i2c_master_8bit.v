module i2c_master_8bit (
    input              clk,
    input              rst,
    input              start,
    input      [7:0]   din,
    output reg         sda,
    output reg         scl
);

    // Clock divider to generate a slower timing enable for I2C bit sequencing.
    // Adjust CLK_DIV as needed for the desired SCL rate relative to clk.
    parameter CLK_DIV = 250;

    reg [15:0] div_cnt;
    reg        tick;

    reg [7:0] data_reg;
    reg [2:0] bit_cnt;

    reg [2:0] state;

    localparam ST_IDLE    = 3'd0;
    localparam ST_START   = 3'd1;
    localparam ST_BIT_LOW = 3'd2;
    localparam ST_BIT_HIGH= 3'd3;
    localparam ST_STOP_0  = 3'd4;
    localparam ST_STOP_1  = 3'd5;
    localparam ST_STOP_2  = 3'd6;

    // Clock divider: generates a single-cycle tick
    always @(posedge clk or posedge rst) begin
        if (rst) begin
            div_cnt <= 16'd0;
            tick    <= 1'b0;
        end else begin
            if (div_cnt == (CLK_DIV - 1)) begin
                div_cnt <= 16'd0;
                tick    <= 1'b1;
            end else begin
                div_cnt <= div_cnt + 16'd1;
                tick    <= 1'b0;
            end
        end
    end

    // I2C transmit state machine
    // Behavior:
    //  - Idle bus: SDA=1, SCL=1
    //  - On start: generate START condition
    //  - Transmit 8 bits, MSB first
    //  - Generate STOP condition
    always @(posedge clk or posedge rst) begin
        if (rst) begin
            state    <= ST_IDLE;
            data_reg <= 8'h00;
            bit_cnt  <= 3'd7;
            sda      <= 1'b1;
            scl      <= 1'b1;
        end else if (tick) begin
            case (state)
                ST_IDLE: begin
                    sda <= 1'b1;
                    scl <= 1'b1;
                    if (start) begin
                        data_reg <= din;
                        bit_cnt  <= 3'd7;
                        state    <= ST_START;
                    end
                end

                // START condition: SDA goes low while SCL is high
                ST_START: begin
                    sda   <= 1'b0;
                    scl   <= 1'b1;
                    state <= ST_BIT_LOW;
                end

                // Drive next data bit while SCL is low
                ST_BIT_LOW: begin
                    scl <= 1'b0;
                    sda <= data_reg[bit_cnt];
                    state <= ST_BIT_HIGH;
                end

                // Clock high: receiver samples data
                ST_BIT_HIGH: begin
                    scl <= 1'b1;
                    sda <= data_reg[bit_cnt];
                    if (bit_cnt == 3'd0) begin
                        state <= ST_STOP_0;
                    end else begin
                        bit_cnt <= bit_cnt - 3'd1;
                        state   <= ST_BIT_LOW;
                    end
                end

                // Prepare STOP: pull SCL low and SDA low
                ST_STOP_0: begin
                    scl   <= 1'b0;
                    sda   <= 1'b0;
                    state <= ST_STOP_1;
                end

                // Raise SCL while keeping SDA low
                ST_STOP_1: begin
                    scl   <= 1'b1;
                    sda   <= 1'b0;
                    state <= ST_STOP_2;
                end

                // STOP condition: SDA goes high while SCL is high
                ST_STOP_2: begin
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