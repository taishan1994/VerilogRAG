module iot_node_controller (
    input  wire clk,
    input  wire rst,
    input  wire sensor,
    input  wire tx_en,
    output reg  tx,
    output reg  sleep
);

    // State encoding
    localparam [1:0]
        ST_IDLE     = 2'b00,
        ST_COLLECT  = 2'b01,
        ST_TRANSMIT = 2'b10,
        ST_SLEEP    = 2'b11;

    // Number of cycles used to emulate data collection
    localparam [2:0] COLLECT_CYCLES = 3'd3;

    reg [1:0] state;
    reg [2:0] collect_cnt;
    reg [2:0] bit_cnt;
    reg [7:0] data_reg;
    reg [7:0] event_count;
    reg       sensor_d;

    wire sensor_rise;
    assign sensor_rise = sensor & ~sensor_d;

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            state       <= ST_IDLE;
            collect_cnt <= 3'd0;
            bit_cnt     <= 3'd0;
            data_reg    <= 8'd0;
            event_count <= 8'd0;
            sensor_d    <= 1'b0;
            tx          <= 1'b0;
            sleep       <= 1'b0;
        end else begin
            // Register sensor for rising-edge detection
            sensor_d <= sensor;

            case (state)
                ST_IDLE: begin
                    tx          <= 1'b0;
                    sleep       <= 1'b0;
                    collect_cnt <= 3'd0;
                    bit_cnt     <= 3'd0;

                    // Start a new transaction when a sensor trigger arrives
                    if (sensor_rise) begin
                        state       <= ST_COLLECT;
                        collect_cnt <= 3'd0;
                        event_count <= event_count + 8'd1;
                        data_reg    <= event_count + 8'd1; // Collected payload
                    end
                end

                ST_COLLECT: begin
                    tx    <= 1'b0;
                    sleep <= 1'b0;

                    // Emulate data collection over a few clock cycles
                    if (collect_cnt == COLLECT_CYCLES) begin
                        state   <= ST_TRANSMIT;
                        bit_cnt <= 3'd7; // Transmit MSB first
                    end else begin
                        collect_cnt <= collect_cnt + 3'd1;
                    end
                end

                ST_TRANSMIT: begin
                    sleep <= 1'b0;

                    // Transmit one bit per clock when tx_en is asserted
                    if (tx_en) begin
                        tx <= data_reg[bit_cnt];

                        if (bit_cnt == 3'd0) begin
                            state <= ST_SLEEP;
                        end else begin
                            bit_cnt <= bit_cnt - 3'd1;
                        end
                    end
                end

                ST_SLEEP: begin
                    tx    <= 1'b0;
                    sleep <= 1'b1;

                    // Wake up only on a new sensor trigger
                    if (sensor_rise) begin
                        state       <= ST_COLLECT;
                        sleep       <= 1'b0;
                        collect_cnt <= 3'd0;
                        event_count <= event_count + 8'd1;
                        data_reg    <= event_count + 8'd1; // Collected payload
                    end
                end

                default: begin
                    state       <= ST_IDLE;
                    collect_cnt <= 3'd0;
                    bit_cnt     <= 3'd0;
                    data_reg    <= 8'd0;
                    tx          <= 1'b0;
                    sleep       <= 1'b0;
                end
            endcase
        end
    end

endmodule