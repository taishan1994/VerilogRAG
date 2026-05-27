module sha256 (
    input              clk,
    input              rst,
    input              start,
    input      [511:0] d,
    output reg [255:0] h,
    output reg         done
);

    // -------------------------------------------------------------------------
    // SHA-256 single-block hash core
    // - Input d is one complete 512-bit message block, already padded.
    // - start must be asserted for one clock when the core is idle.
    // - done pulses high for one clock when h is valid.
    // -------------------------------------------------------------------------

    // Working variables for the 64 compression rounds
    reg [31:0] a, b, c, d_reg, e, f, g, h_reg;

    // Latched input message block
    reg [511:0] block_reg;

    // Round counter and busy flag
    reg [6:0] round;
    reg       busy;

    // Combinational message schedule W[0..63]
    reg [31:0] W [0:63];

    integer i;

    // Initial hash values defined by SHA-256
    localparam [31:0] H0_INIT = 32'h6a09e667;
    localparam [31:0] H1_INIT = 32'hbb67ae85;
    localparam [31:0] H2_INIT = 32'h3c6ef372;
    localparam [31:0] H3_INIT = 32'ha54ff53a;
    localparam [31:0] H4_INIT = 32'h510e527f;
    localparam [31:0] H5_INIT = 32'h9b05688c;
    localparam [31:0] H6_INIT = 32'h1f83d9ab;
    localparam [31:0] H7_INIT = 32'h5be0cd19;

    // -------------------------------------------------------------------------
    // Helper functions
    // -------------------------------------------------------------------------

    function [31:0] rotr32;
        input [31:0] x;
        input [4:0]  n;
        begin
            rotr32 = (x >> n) | (x << (32 - n));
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
            big_sigma0 = rotr32(x, 2) ^ rotr32(x, 13) ^ rotr32(x, 22);
        end
    endfunction

    function [31:0] big_sigma1;
        input [31:0] x;
        begin
            big_sigma1 = rotr32(x, 6) ^ rotr32(x, 11) ^ rotr32(x, 25);
        end
    endfunction

    function [31:0] small_sigma0;
        input [31:0] x;
        begin
            small_sigma0 = rotr32(x, 7) ^ rotr32(x, 18) ^ (x >> 3);
        end
    endfunction

    function [31:0] small_sigma1;
        input [31:0] x;
        begin
            small_sigma1 = rotr32(x, 17) ^ rotr32(x, 19) ^ (x >> 10);
        end
    endfunction

    function [31:0] K;
        input [6:0] idx;
        begin
            case (idx)
                7'd0  : K = 32'h428a2f98;  7'd1  : K = 32'h71374491;
                7'd2  : K = 32'hb5c0fbcf;  7'd3  : K = 32'he9b5dba5;
                7'd4  : K = 32'h3956c25b;  7'd5  : K = 32'h59f111f1;
                7'd6  : K = 32'h923f82a4;  7'd7  : K = 32'hab1c5ed5;
                7'd8  : K = 32'hd807aa98;  7'd9  : K = 32'h12835b01;
                7'd10 : K = 32'h243185be;  7'd11 : K = 32'h550c7dc3;
                7'd12 : K = 32'h72be5d74;  7'd13 : K = 32'h80deb1fe;
                7'd14 : K = 32'h9bdc06a7;  7'd15 : K = 32'hc19bf174;
                7'd16 : K = 32'he49b69c1;  7'd17 : K = 32'hefbe4786;
                7'd18 : K = 32'h0fc19dc6;  7'd19 : K = 32'h240ca1cc;
                7'd20 : K = 32'h2de92c6f;  7'd21 : K = 32'h4a7484aa;
                7'd22 : K = 32'h5cb0a9dc;  7'd23 : K = 32'h76f988da;
                7'd24 : K = 32'h983e5152;  7'd25 : K = 32'ha831c66d;
                7'd26 : K = 32'hb00327c8;  7'd27 : K = 32'hbf597fc7;
                7'd28 : K = 32'hc6e00bf3;  7'd29 : K = 32'hd5a79147;
                7'd30 : K = 32'h06ca6351;  7'd31 : K = 32'h14292967;
                7'd32 : K = 32'h27b70a85;  7'd33 : K = 32'h2e1b2138;
                7'd34 : K = 32'h4d2c6dfc;  7'd35 : K = 32'h53380d13;
                7'd36 : K = 32'h650a7354;  7'd37 : K = 32'h766a0abb;
                7'd38 : K = 32'h81c2c92e;  7'd39 : K = 32'h92722c85;
                7'd40 : K = 32'ha2bfe8a1;  7'd41 : K = 32'ha81a664b;
                7'd42 : K = 32'hc24b8b70;  7'd43 : K = 32'hc76c51a3;
                7'd44 : K = 32'hd192e819;  7'd45 : K = 32'hd6990624;
                7'd46 : K = 32'hf40e3585;  7'd47 : K = 32'h106aa070;
                7'd48 : K = 32'h19a4c116;  7'd49 : K = 32'h1e376c08;
                7'd50 : K = 32'h2748774c;  7'd51 : K = 32'h34b0bcb5;
                7'd52 : K = 32'h391c0cb3;  7'd53 : K = 32'h4ed8aa4a;
                7'd54 : K = 32'h5b9cca4f;  7'd55 : K = 32'h682e6ff3;
                7'd56 : K = 32'h748f82ee;  7'd57 : K = 32'h78a5636f;
                7'd58 : K = 32'h84c87814;  7'd59 : K = 32'h8cc70208;
                7'd60 : K = 32'h90befffa;  7'd61 : K = 32'ha4506ceb;
                7'd62 : K = 32'hbef9a3f7;  7'd63 : K = 32'hc67178f2;
                default: K = 32'h00000000;
            endcase
        end
    endfunction

    // -------------------------------------------------------------------------
    // Message schedule generation from the latched 512-bit input block.
    // This avoids the incorrect sequential dependency caused by building W[]
    // with non-blocking assignments in a clocked process.
    // -------------------------------------------------------------------------
    always @* begin
        for (i = 0; i < 16; i = i + 1) begin
            W[i] = block_reg[511 - (i*32) -: 32];
        end

        for (i = 16; i < 64; i = i + 1) begin
            W[i] = W[i-16] + small_sigma0(W[i-15]) + W[i-7] + small_sigma1(W[i-2]);
        end
    end

    // Current round combinational values
    wire [31:0] temp1;
    wire [31:0] temp2;
    wire [31:0] a_next, b_next, c_next, d_next, e_next, f_next, g_next, h_next;

    assign temp1 = h_reg + big_sigma1(e) + ch(e, f, g) + K(round) + W[round];
    assign temp2 = big_sigma0(a) + maj(a, b, c);

    assign a_next = temp1 + temp2;
    assign b_next = a;
    assign c_next = b;
    assign d_next = c;
    assign e_next = d_reg + temp1;
    assign f_next = e;
    assign g_next = f;
    assign h_next = g;

    // -------------------------------------------------------------------------
    // Sequential control and state update
    // -------------------------------------------------------------------------
    always @(posedge clk or posedge rst) begin
        if (rst) begin
            a        <= 32'd0;
            b        <= 32'd0;
            c        <= 32'd0;
            d_reg    <= 32'd0;
            e        <= 32'd0;
            f        <= 32'd0;
            g        <= 32'd0;
            h_reg    <= 32'd0;
            block_reg<= 512'd0;
            round    <= 7'd0;
            busy     <= 1'b0;
            done     <= 1'b0;
            h        <= 256'd0;
        end else begin
            // done is a one-cycle pulse
            done <= 1'b0;

            // Accept a new block only when idle
            if (start && !busy) begin
                block_reg <= d;

                // Initialize working variables
                a     <= H0_INIT;
                b     <= H1_INIT;
                c     <= H2_INIT;
                d_reg <= H3_INIT;
                e     <= H4_INIT;
                f     <= H5_INIT;
                g     <= H6_INIT;
                h_reg <= H7_INIT;

                round <= 7'd0;
                busy  <= 1'b1;
            end else if (busy) begin
                if (round == 7'd63) begin
                    // Final round completed: accumulate with initial hash values
                    h[255:224] <= H0_INIT + a_next;
                    h[223:192] <= H1_INIT + b_next;
                    h[191:160] <= H2_INIT + c_next;
                    h[159:128] <= H3_INIT + d_next;
                    h[127:96]  <= H4_INIT + e_next;
                    h[95:64]   <= H5_INIT + f_next;
                    h[63:32]   <= H6_INIT + g_next;
                    h[31:0]    <= H7_INIT + h_next;

                    // Optional register update of working variables
                    a     <= a_next;
                    b     <= b_next;
                    c     <= c_next;
                    d_reg <= d_next;
                    e     <= e_next;
                    f     <= f_next;
                    g     <= g_next;
                    h_reg <= h_next;

                    busy  <= 1'b0;
                    done  <= 1'b1;
                    round <= 7'd0;
                end else begin
                    // Advance to the next compression round
                    a     <= a_next;
                    b     <= b_next;
                    c     <= c_next;
                    d_reg <= d_next;
                    e     <= e_next;
                    f     <= f_next;
                    g     <= g_next;
                    h_reg <= h_next;
                    round <= round + 7'd1;
                end
            end
        end
    end

endmodule