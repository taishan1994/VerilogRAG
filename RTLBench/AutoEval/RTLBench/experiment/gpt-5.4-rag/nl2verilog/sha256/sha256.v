module sha256 (
    input              clk,
    input              rst,
    input              start,
    input  [511:0]     d,
    output reg [255:0] h,
    output reg         done
);

    // ------------------------------------------------------------------------
    // State machine
    // ------------------------------------------------------------------------
    localparam [1:0] ST_IDLE  = 2'd0;
    localparam [1:0] ST_PREP  = 2'd1;
    localparam [1:0] ST_ROUND = 2'd2;
    localparam [1:0] ST_DONE  = 2'd3;

    reg [1:0] state;

    // ------------------------------------------------------------------------
    // SHA-256 initial hash values
    // ------------------------------------------------------------------------
    localparam [31:0] H0_INIT = 32'h6a09e667;
    localparam [31:0] H1_INIT = 32'hbb67ae85;
    localparam [31:0] H2_INIT = 32'h3c6ef372;
    localparam [31:0] H3_INIT = 32'ha54ff53a;
    localparam [31:0] H4_INIT = 32'h510e527f;
    localparam [31:0] H5_INIT = 32'h9b05688c;
    localparam [31:0] H6_INIT = 32'h1f83d9ab;
    localparam [31:0] H7_INIT = 32'h5be0cd19;

    // ------------------------------------------------------------------------
    // Working variables
    // ------------------------------------------------------------------------
    reg [31:0] a, b, c, d_reg, e, f, g, hh;
    reg [6:0]  round;

    // Message schedule
    reg [31:0] w_mem [0:63];

    integer i;

    // ------------------------------------------------------------------------
    // SHA-256 helper functions
    // ------------------------------------------------------------------------
    function [31:0] rotr;
        input [31:0] x;
        input [4:0]  n;
        begin
            rotr = (x >> n) | (x << (32 - n));
        end
    endfunction

    function [31:0] ch;
        input [31:0] x, y, z;
        begin
            ch = (x & y) ^ (~x & z);
        end
    endfunction

    function [31:0] maj;
        input [31:0] x, y, z;
        begin
            maj = (x & y) ^ (x & z) ^ (y & z);
        end
    endfunction

    function [31:0] big_sigma0;
        input [31:0] x;
        begin
            big_sigma0 = rotr(x, 2) ^ rotr(x, 13) ^ rotr(x, 22);
        end
    endfunction

    function [31:0] big_sigma1;
        input [31:0] x;
        begin
            big_sigma1 = rotr(x, 6) ^ rotr(x, 11) ^ rotr(x, 25);
        end
    endfunction

    function [31:0] small_sigma0;
        input [31:0] x;
        begin
            small_sigma0 = rotr(x, 7) ^ rotr(x, 18) ^ (x >> 3);
        end
    endfunction

    function [31:0] small_sigma1;
        input [31:0] x;
        begin
            small_sigma1 = rotr(x, 17) ^ rotr(x, 19) ^ (x >> 10);
        end
    endfunction

    function [31:0] k_const;
        input [6:0] idx;
        begin
            case (idx)
                7'd0:  k_const = 32'h428a2f98;
                7'd1:  k_const = 32'h71374491;
                7'd2:  k_const = 32'hb5c0fbcf;
                7'd3:  k_const = 32'he9b5dba5;
                7'd4:  k_const = 32'h3956c25b;
                7'd5:  k_const = 32'h59f111f1;
                7'd6:  k_const = 32'h923f82a4;
                7'd7:  k_const = 32'hab1c5ed5;
                7'd8:  k_const = 32'hd807aa98;
                7'd9:  k_const = 32'h12835b01;
                7'd10: k_const = 32'h243185be;
                7'd11: k_const = 32'h550c7dc3;
                7'd12: k_const = 32'h72be5d74;
                7'd13: k_const = 32'h80deb1fe;
                7'd14: k_const = 32'h9bdc06a7;
                7'd15: k_const = 32'hc19bf174;
                7'd16: k_const = 32'he49b69c1;
                7'd17: k_const = 32'hefbe4786;
                7'd18: k_const = 32'h0fc19dc6;
                7'd19: k_const = 32'h240ca1cc;
                7'd20: k_const = 32'h2de92c6f;
                7'd21: k_const = 32'h4a7484aa;
                7'd22: k_const = 32'h5cb0a9dc;
                7'd23: k_const = 32'h76f988da;
                7'd24: k_const = 32'h983e5152;
                7'd25: k_const = 32'ha831c66d;
                7'd26: k_const = 32'hb00327c8;
                7'd27: k_const = 32'hbf597fc7;
                7'd28: k_const = 32'hc6e00bf3;
                7'd29: k_const = 32'hd5a79147;
                7'd30: k_const = 32'h06ca6351;
                7'd31: k_const = 32'h14292967;
                7'd32: k_const = 32'h27b70a85;
                7'd33: k_const = 32'h2e1b2138;
                7'd34: k_const = 32'h4d2c6dfc;
                7'd35: k_const = 32'h53380d13;
                7'd36: k_const = 32'h650a7354;
                7'd37: k_const = 32'h766a0abb;
                7'd38: k_const = 32'h81c2c92e;
                7'd39: k_const = 32'h92722c85;
                7'd40: k_const = 32'ha2bfe8a1;
                7'd41: k_const = 32'ha81a664b;
                7'd42: k_const = 32'hc24b8b70;
                7'd43: k_const = 32'hc76c51a3;
                7'd44: k_const = 32'hd192e819;
                7'd45: k_const = 32'hd6990624;
                7'd46: k_const = 32'hf40e3585;
                7'd47: k_const = 32'h106aa070;
                7'd48: k_const = 32'h19a4c116;
                7'd49: k_const = 32'h1e376c08;
                7'd50: k_const = 32'h2748774c;
                7'd51: k_const = 32'h34b0bcb5;
                7'd52: k_const = 32'h391c0cb3;
                7'd53: k_const = 32'h4ed8aa4a;
                7'd54: k_const = 32'h5b9cca4f;
                7'd55: k_const = 32'h682e6ff3;
                7'd56: k_const = 32'h748f82ee;
                7'd57: k_const = 32'h78a5636f;
                7'd58: k_const = 32'h84c87814;
                7'd59: k_const = 32'h8cc70208;
                7'd60: k_const = 32'h90befffa;
                7'd61: k_const = 32'ha4506ceb;
                7'd62: k_const = 32'hbef9a3f7;
                7'd63: k_const = 32'hc67178f2;
                default: k_const = 32'h00000000;
            endcase
        end
    endfunction

    // ------------------------------------------------------------------------
    // Combinational round calculation
    // ------------------------------------------------------------------------
    wire [31:0] temp1, temp2;
    wire [31:0] a_next, b_next, c_next, d_next, e_next, f_next, g_next, h_next;

    assign temp1 = hh + big_sigma1(e) + ch(e, f, g) + k_const(round) + w_mem[round];
    assign temp2 = big_sigma0(a) + maj(a, b, c);

    assign a_next = temp1 + temp2;
    assign b_next = a;
    assign c_next = b;
    assign d_next = c;
    assign e_next = d_reg + temp1;
    assign f_next = e;
    assign g_next = f;
    assign h_next = g;

    // ------------------------------------------------------------------------
    // Main sequential logic
    // ------------------------------------------------------------------------
    always @(posedge clk) begin
        if (rst) begin
            state <= ST_IDLE;
            done  <= 1'b0;
            h     <= 256'd0;
            round <= 7'd0;
            a     <= 32'd0;
            b     <= 32'd0;
            c     <= 32'd0;
            d_reg <= 32'd0;
            e     <= 32'd0;
            f     <= 32'd0;
            g     <= 32'd0;
            hh    <= 32'd0;

            for (i = 0; i < 64; i = i + 1) begin
                w_mem[i] <= 32'd0;
            end
        end else begin
            case (state)
                ST_IDLE: begin
                    done <= 1'b0;
                    if (start) begin
                        state <= ST_PREP;
                    end
                end

                ST_PREP: begin
                    // Load input block into the first 16 words of the schedule.
                    // Input is interpreted as 16 big-endian 32-bit words.
                    for (i = 0; i < 16; i = i + 1) begin
                        w_mem[i] <= d[511 - (i*32) -: 32];
                    end

                    // Expand the remaining schedule words.
                    for (i = 16; i < 64; i = i + 1) begin
                        w_mem[i] <= small_sigma1(w_mem[i-2]) + w_mem[i-7] +
                                    small_sigma0(w_mem[i-15]) + w_mem[i-16];
                    end

                    // Initialize working variables.
                    a     <= H0_INIT;
                    b     <= H1_INIT;
                    c     <= H2_INIT;
                    d_reg <= H3_INIT;
                    e     <= H4_INIT;
                    f     <= H5_INIT;
                    g     <= H6_INIT;
                    hh    <= H7_INIT;
                    round <= 7'd0;

                    state <= ST_ROUND;
                end

                ST_ROUND: begin
                    a     <= a_next;
                    b     <= b_next;
                    c     <= c_next;
                    d_reg <= d_next;
                    e     <= e_next;
                    f     <= f_next;
                    g     <= g_next;
                    hh    <= h_next;

                    if (round == 7'd63) begin
                        h <= {
                            H0_INIT + a_next,
                            H1_INIT + b_next,
                            H2_INIT + c_next,
                            H3_INIT + d_next,
                            H4_INIT + e_next,
                            H5_INIT + f_next,
                            H6_INIT + g_next,
                            H7_INIT + h_next
                        };
                        done  <= 1'b1;
                        state <= ST_DONE;
                    end else begin
                        round <= round + 7'd1;
                    end
                end

                ST_DONE: begin
                    // Hold done high until start is deasserted.
                    done <= 1'b1;
                    if (!start) begin
                        state <= ST_IDLE;
                        done  <= 1'b0;
                    end
                end

                default: begin
                    state <= ST_IDLE;
                end
            endcase
        end
    end

endmodule