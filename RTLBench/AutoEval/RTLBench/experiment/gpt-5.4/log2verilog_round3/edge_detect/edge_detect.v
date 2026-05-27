module edge_detect (
  input  wire clk,
  input  wire rst,
  input  wire a,
  output reg  rise,
  output reg  down
);

  // Register to hold previous value of input signal 'a'
  reg a_prev;

  // Edge detection logic with active-high asynchronous reset
  always @(posedge clk or posedge rst) begin
    if (rst) begin
      a_prev <= 1'b0;
      rise   <= 1'b0;
      down   <= 1'b0;
    end else begin
      // Generate single-cycle pulse on rising edge of 'a'
      rise <= (~a_prev) & a;

      // Generate single-cycle pulse on falling edge of 'a'
      down <= a_prev & (~a);

      // Store current value for next cycle comparison
      a_prev <= a;
    end
  end

endmodule