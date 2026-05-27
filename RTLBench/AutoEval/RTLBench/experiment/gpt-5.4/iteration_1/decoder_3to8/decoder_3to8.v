module decoder_3to8(y, d);
// 3-to-8 decoder
// input : d[2:0]
// output: y[7:0]

input  [2:0] d;
output [7:0] y;

// Decode each input combination into a one-hot output
assign y[0] = ~d[2] & ~d[1] & ~d[0];
assign y[1] = ~d[2] & ~d[1] &  d[0];
assign y[2] = ~d[2] &  d[1] & ~d[0];
assign y[3] = ~d[2] &  d[1] &  d[0];
assign y[4] =  d[2] & ~d[1] & ~d[0];
assign y[5] =  d[2] & ~d[1] &  d[0];
assign y[6] =  d[2] &  d[1] & ~d[0];
assign y[7] =  d[2] &  d[1] &  d[0];

endmodule