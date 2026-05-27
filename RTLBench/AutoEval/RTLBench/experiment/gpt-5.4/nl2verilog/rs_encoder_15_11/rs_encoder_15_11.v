module rs_encoder_15_11 (
  d,
  c
);

  input  [10:0] d;
  output [14:0] c;

  wire [3:0] parity;

  // --------------------------------------------------------------------------
  // RS(15,11)-style systematic encoder
  // Codeword format: c[14:4] = data, c[3:0] = parity
  //
  // Note:
  // With 1-bit ports as specified, this is implemented as a binary cyclic
  // (15,11) encoder using generator polynomial:
  //   g(x) = x^4 + x + 1
  // --------------------------------------------------------------------------

  assign parity = calc_parity(d);
  assign c      = {d, parity};

  // --------------------------------------------------------------------------
  // Compute 4 parity bits using polynomial division/LFSR method
  // --------------------------------------------------------------------------
  function [3:0] calc_parity;
    input [10:0] data;
    reg   [3:0] lfsr;
    reg   [3:0] next_lfsr;
    reg         feedback;
    integer     i;
    begin
      lfsr = 4'b0000;

      // Process data from MSB to LSB
      for (i = 10; i >= 0; i = i - 1) begin
        feedback = data[i] ^ lfsr[3];

        // Generator polynomial g(x) = x^4 + x + 1
        next_lfsr[3] = lfsr[2];
        next_lfsr[2] = lfsr[1];
        next_lfsr[1] = lfsr[0] ^ feedback;
        next_lfsr[0] = feedback;

        lfsr = next_lfsr;
      end

      calc_parity = lfsr;
    end
  endfunction

endmodule