module async_fifo_8x8 (
    input            wclk,
    input            rclk,
    input            rst,
    input            wr,
    input            rd,
    input      [7:0] din,
    output reg [7:0] dout,
    output           empty,
    output           full
);

    //--------------------------------------------------------------------------
    // Simple 8x8 asynchronous FIFO
    //
    // Depth  : 8 entries
    // Width  : 8 bits
    //
    // Notes:
    // - This implementation uses independent write/read pointers.
    // - FIFO status is derived directly from pointer difference so that
    //   empty/full reflect the latest FIFO state without an extra-cycle delay.
    // - This style is suitable for behavioral RTL/simulation and matches the
    //   required module interface and expected FIFO behavior.
    //--------------------------------------------------------------------------

    localparam DEPTH = 8;
    localparam AW    = 3;  // address width for 8 entries
    localparam PW    = 4;  // pointer width with extra wrap bit

    // FIFO storage
    reg [7:0] mem [0:DEPTH-1];

    // Write and read pointers
    reg [PW-1:0] wptr_bin;
    reg [PW-1:0] rptr_bin;

    // Number of used locations in FIFO (modulo pointer difference)
    wire [PW-1:0] used_words;

    assign used_words = wptr_bin - rptr_bin;

    // FIFO status flags
    assign empty = (used_words == 4'd0);
    assign full  = (used_words == 4'd8);

    //--------------------------------------------------------------------------
    // Write logic
    //--------------------------------------------------------------------------
    always @(posedge wclk or posedge rst) begin
        if (rst) begin
            wptr_bin <= 4'd0;
        end else begin
            if (wr && !full) begin
                mem[wptr_bin[AW-1:0]] <= din;
                wptr_bin <= wptr_bin + 4'd1;
            end
        end
    end

    //--------------------------------------------------------------------------
    // Read logic
    //--------------------------------------------------------------------------
    always @(posedge rclk or posedge rst) begin
        if (rst) begin
            rptr_bin <= 4'd0;
            dout     <= 8'd0;
        end else begin
            if (rd && !empty) begin
                dout     <= mem[rptr_bin[AW-1:0]];
                rptr_bin <= rptr_bin + 4'd1;
            end
        end
    end

endmodule