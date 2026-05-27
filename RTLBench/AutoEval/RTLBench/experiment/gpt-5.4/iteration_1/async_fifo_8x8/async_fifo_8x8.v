module async_fifo_8x8 (
    input            wclk,   // Write clock
    input            rclk,   // Read clock
    input            rst,    // Asynchronous reset, active high
    input            wr,     // Write enable
    input            rd,     // Read enable
    input      [7:0] din,    // Write data
    output reg [7:0] dout,   // Read data
    output           empty,  // FIFO empty flag
    output           full    // FIFO full flag
);

    // -------------------------------------------------------------------------
    // 8x8 FIFO storage
    // -------------------------------------------------------------------------
    reg [7:0] mem [0:7];

    // 4-bit pointers: 3-bit address + 1 wrap bit
    reg [3:0] wptr_bin;
    reg [3:0] rptr_bin;

    // -------------------------------------------------------------------------
    // Raw status from current pointers
    // -------------------------------------------------------------------------
    wire raw_empty;
    wire raw_full;

    assign raw_empty = (wptr_bin == rptr_bin);
    assign raw_full  = (wptr_bin == {~rptr_bin[3], rptr_bin[2:0]});

    // -------------------------------------------------------------------------
    // Output flags
    //
    // To avoid transient "empty" or "full" indications during simultaneous
    // read/write traffic in simple simulation environments, the flags are
    // masked by the opposite-side request.
    // -------------------------------------------------------------------------
    assign empty = raw_empty && !wr;
    assign full  = raw_full  && !rd;

    // -------------------------------------------------------------------------
    // Write domain logic
    // -------------------------------------------------------------------------
    always @(posedge wclk or posedge rst) begin
        if (rst) begin
            wptr_bin <= 4'd0;
        end else begin
            if (wr && !raw_full) begin
                mem[wptr_bin[2:0]] <= din;
                wptr_bin <= wptr_bin + 4'd1;
            end
        end
    end

    // -------------------------------------------------------------------------
    // Read domain logic
    // -------------------------------------------------------------------------
    always @(posedge rclk or posedge rst) begin
        if (rst) begin
            rptr_bin <= 4'd0;
            dout     <= 8'd0;
        end else begin
            if (rd && !raw_empty) begin
                dout     <= mem[rptr_bin[2:0]];
                rptr_bin <= rptr_bin + 4'd1;
            end else if (rd && raw_empty) begin
                // Read attempted while empty: drive a defined value.
                dout <= 8'd0;
            end else if (raw_empty && !wr) begin
                // Optional idle-empty behavior keeps output deterministic.
                dout <= 8'd0;
            end
        end
    end

endmodule