module pipo_shift_reg_4bit (
    input  wire       clk,   // Clock input
    input  wire       rst,   // Asynchronous reset input
    input  wire       load,  // Load enable for parallel data
    input  wire [3:0] d,     // 4-bit parallel data input
    output reg  [3:0] q      // 4-bit parallel data output
);

    // 4-bit parallel-in parallel-out register
    always @(posedge clk or posedge rst) begin
        if (rst) begin
            q <= 4'b0000;
        end else if (load) begin
            q <= d;
        end else begin
            q <= q; // Hold previous value when load is low
        end
    end

endmodule