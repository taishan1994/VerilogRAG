module edge_detect (
  input  wire clk,
  input  wire rst,
  input  wire a,
  output reg  rise,
  output reg  down
);

  // Store previous value of input signal 'a'
  reg a_prev;

  // Edge detection logic with active-high reset
  always @(posedge clk or posedge rst) begin
    if (rst) begin
      a_prev <= 1'b0;
      rise   <= 1'b0;
      down   <= 1'b0;
    end else begin
      // Generate one-clock pulse on rising or falling edge
      rise <=  a & ~a_prev;
      down <= ~a &  a_prev;

      // Update previous state
      a_prev <= a;
    end
  end

endmodule