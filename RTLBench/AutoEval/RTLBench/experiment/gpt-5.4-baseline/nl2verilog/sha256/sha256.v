module sha256 (
    input              clk,
    input              rst,
    input              start,
    input      [511:0] d,
    output reg [255:0] h,
    output reg         done
);

    // SHA-256 initial hash values
    localparam [31:0] H0_INIT = 32'h6a09e667;
    localparam [31:0] H1_INIT = 32'hbb67ae85;
    localparam [31:0] H2_INIT = 32'h3c6ef372;
    localparam [31:0] H3_INIT = 32'ha54ff53a;
    localparam [31:0] H4_INIT = 32'h510e527f;
    localparam [31:0] H5_INIT = 32'h9b05688c;
    localparam [31:0] H6_INIT = 32'h1f83d9ab;
    localparam [31:0] H7_INIT = 32'h5be0cd19;

    // Internal state
    reg        busy;
    reg [6:0]  round;

    // Working variables
    reg [31:0] a_reg, b_reg, c_reg, d_reg;
    reg [31:0] e_reg, f_reg, g_reg, h_reg;

    // 16-word circular message schedule buffer
    reg [31:0] w_mem [0:15];

    // Combinational round values
    reg [31:0] w_t;
    reg [31:0] t1;
    reg [31:0] t2;
    reg [31:0] a_n, b_n, c_n, d_n;
    reg [31:0] e_n, f_n, g_n, h_n;

    // Rotate-right function
    function [31:0] rotr32;
        input [31:0] x;
        input [4:0]  n;
        begin
            rotr32 = (x >> n) | (x << (32 - n));
        end
    endfunction

    // SHA-256 functions
    function [31:0] ch32;
        input [31:0] x, y, z;
        begin
            ch32 = (x & y) ^ (~x & z);
        end
    endfunction

    function [31:0] maj32;
        input [31:0] x, y, z;
        begin
            maj32 = (x & y) ^ (x & z) ^ (y & z);
        end
    endfunction

    function [31:0] bsig0;
        input [31:0] x;
        begin
            bsig0 = rotr32(x, 2) ^ rotr32(x, 13) ^ rotr32(x, 22);
        end
    endfunction

    function [31:0] bsig1;
        input [31:0] x;
        begin
            bsig1 = rotr32(x, 6) ^ rotr32(x, 11) ^ rotr32(x, 25);
        end
    endfunction

    function [31:0] ssig0;
        input [31:0] x;
        begin
            ssig0 = rotr32(x, 7) ^ rotr32(x, 18) ^ (x >> 3);
        end
    endfunction

    function [31:0] ssig1;
        input [31:0] x;
        begin
            ssig1 = rotr32(x, 17) ^ rotr32(x, 19) ^ (x >> 10);
        end
    endfunction

    // Round constant K[t]
    function [31:0] k_const;
        input [6:0] t;
        begin
            case (t)
                7'd0  : k_const = 32'h428a2f98;
                7'd1  : k_const = 32'h71374491;
                7'd2  : k_const = 32'hb5c0fbcf;
                7'd3  : k_const = 32'he9b5dba5;
                7'd4  : k_const = 32'h3956c25b;
                7'd5  : k_const = 32'h59f111f1;
                7'd6  : k_const = 32'h923f82a4;
                7'd7  : k_const = 32'hab1c5ed5;
                7'd8  : k_const = 32'hd807aa98;
                7'd9  : k_const = 32'h12835b01;
                7'd10 : k_const = 32'h243185be;
                7'd11 : k_const = 32'h550c7dc3;
                7'd12 : k_const = 32'h72be5d74;
                7'd13 : k_const = 32'h80deb1fe;
                7'd14 : k_const = 32'h9bdc06a7;
                7'd15 : k_const = 32'hc19bf174;
                7'd16 : k_const = 32'he49b69c1;
                7'd17 : k_const = 32'hefbe4786;
                7'd18 : k_const = 32'h0fc19dc6;
                7'd19 : k_const = 32'h240ca1cc;
                7'd20 : k_const = 32'h2de92c6f;
                7'd21 : k_const = 32'h4a7484aa;
                7'd22 : k_const = 32'h5cb0a9dc;
                7'd23 : k_const = 32'h76f988da;
                7'd24 : k_const = 32'h983e5152;
                7'd25 : k_const = 32'ha831c66d;
                7'd26 : k_const = 32'hb00327c8;
                7'd27 : k_const = 32'hbf597fc7;
                7'd28 : k_const = 32'hc6e00bf3;
                7'd29 : k_const = 32'hd5a79147;
                7'd30 : k_const = 32'h06ca6351;
                7'd31 : k_const = 32'h14292967;
                7'd32 : k_const = 32'h27b70a85;
                7'd33 : k_const = 32'h2e1b2138;
                7'd34 : k_const = 32'h4d2c6dfc;
                7'd35 : k_const = 32'h53380d13;
                7'd36 : k_const = 32'h650a7354;
                7'd37 : k_const = 32'h766a0abb;
                7'd38 : k_const = 32'h81c2c92e;
                7'd39 : k_const = 32'h92722c85;
                7'd40 : k_const = 32'ha2bfe8a1;
                7'd41 : k_const = 32'ha81a664b;
                7'd42 : k_const = 32'hc24b8b70;
                7'd43 : k_const = 32'hc76c51a3;
                7'd44 : k_const = 32'hd192e819;
                7'd45 : k_const = 32'hd6990624;
                7'd46 : k_const = 32'hf40e3585;
                7'd47 : k_const = 32'h106aa070;
                7'd48 : k_const = 32'h19a4c116;
                7'd49 : k_const = 32'h1e376c08;
                7'd50 : k_const = 32'h2748774c;
                7'd51 : k_const = 32'h34b0bcb5;
                7'd52 : k_const = 32'h391c0cb3;
                7'd53 : k_const = 32'h4ed8aa4a;
                7'd54 : k_const = 32'h5b9cca4f;
                7'd55 : k_const = 32'h682e6ff3;
                7'd56 : k_const = 32'h748f82ee;
                7'd57 : k_const = 32'h78a5636f;
                7'd58 : k_const = 32'h84c87814;
                7'd59 : k_const = 32'h8cc70208;
                7'd60 : k_const = 32'h90befffa;
                7'd61 : k_const = 32'ha4506ceb;
                7'd62 : k_const = 32'hbef9a3f7;
                7'd63 : k_const = 32'hc67178f2;
                default: k_const = 32'h00000000;
            endcase
        end
    endfunction

    // Round combinational logic
    always @* begin
        if (round < 7'd16) begin
            w_t = w_mem[round[3:0]];
        end else begin
            w_t = ssig1(w_mem[(round - 7'd2)  & 7'h0f]) +
                  w_mem[(round - 7'd7)  & 7'h0f] +
                  ssig0(w_mem[(round - 7'd15) & 7'h0f]) +
                  w_mem[round & 7'h0f];
        end

        t1  = h_reg + bsig1(e_reg) + ch32(e_reg, f_reg, g_reg) + k_const(round) + w_t;
        t2  = bsig0(a_reg) + maj32(a_reg, b_reg, c_reg);

        a_n = t1 + t2;
        b_n = a_reg;
        c_n = b_reg;
        d_n = c_reg;
        e_n = d_reg + t1;
        f_n = e_reg;
        g_n = f_reg;
        h_n = g_reg;
    end

    // Sequential control and state update
    always @(posedge clk or posedge rst) begin
        if (rst) begin
            busy  <= 1'b0;
            round <= 7'd0;
            done  <= 1'b0;
            h     <= 256'd0;

            a_reg <= 32'd0;
            b_reg <= 32'd0;
            c_reg <= 32'd0;
            d_reg <= 32'd0;
            e_reg <= 32'd0;
            f_reg <= 32'd0;
            g_reg <= 32'd0;
            h_reg <= 32'd0;

            w_mem[0]  <= 32'd0;
            w_mem[1]  <= 32'd0;
            w_mem[2]  <= 32'd0;
            w_mem[3]  <= 32'd0;
            w_mem[4]  <= 32'd0;
            w_mem[5]  <= 32'd0;
            w_mem[6]  <= 32'd0;
            w_mem[7]  <= 32'd0;
            w_mem[8]  <= 32'd0;
            w_mem[9]  <= 32'd0;
            w_mem[10] <= 32'd0;
            w_mem[11] <= 32'd0;
            w_mem[12] <= 32'd0;
            w_mem[13] <= 32'd0;
            w_mem[14] <= 32'd0;
            w_mem[15] <= 32'd0;
        end else begin
            if (!busy) begin
                if (start) begin
                    // Start hashing a single 512-bit block
                    busy  <= 1'b1;
                    round <= 7'd0;
                    done  <= 1'b0;

                    // Initialize working variables
                    a_reg <= H0_INIT;
                    b_reg <= H1_INIT;
                    c_reg <= H2_INIT;
                    d_reg <= H3_INIT;
                    e_reg <= H4_INIT;
                    f_reg <= H5_INIT;
                    g_reg <= H6_INIT;
                    h_reg <= H7_INIT;

                    // Load message block words W[0..15]
                    w_mem[0]  <= d[511:480];
                    w_mem[1]  <= d[479:448];
                    w_mem[2]  <= d[447:416];
                    w_mem[3]  <= d[415:384];
                    w_mem[4]  <= d[383:352];
                    w_mem[5]  <= d[351:320];
                    w_mem[6]  <= d[319:288];
                    w_mem[7]  <= d[287:256];
                    w_mem[8]  <= d[255:224];
                    w_mem[9]  <= d[223:192];
                    w_mem[10] <= d[191:160];
                    w_mem[11] <= d[159:128];
                    w_mem[12] <= d[127:96];
                    w_mem[13] <= d[95:64];
                    w_mem[14] <= d[63:32];
                    w_mem[15] <= d[31:0];
                end
            end else begin
                // Update working variables for current round
                a_reg <= a_n;
                b_reg <= b_n;
                c_reg <= c_n;
                d_reg <= d_n;
                e_reg <= e_n;
                f_reg <= f_n;
                g_reg <= g_n;
                h_reg <= h_n;

                // Update circular message schedule buffer for rounds 16..63
                if (round >= 7'd16) begin
                    w_mem[round & 7'h0f] <= w_t;
                end

                // Final round completes the hash
                if (round == 7'd63) begin
                    busy  <= 1'b0;
                    round <= 7'd0;
                    done  <= 1'b1;
                    h     <= {
                        H0_INIT + a_n,
                        H1_INIT + b_n,
                        H2_INIT + c_n,
                        H3_INIT + d_n,
                        H4_INIT + e_n,
                        H5_INIT + f_n,
                        H6_INIT + g_n,
                        H7_INIT + h_n
                    };
                end else begin
                    round <= round + 7'd1;
                end
            end
        end
    end

endmodule