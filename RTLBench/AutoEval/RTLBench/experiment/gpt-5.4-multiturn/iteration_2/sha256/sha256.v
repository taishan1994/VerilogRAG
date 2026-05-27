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

    // Working variables
    reg [31:0] a_r, b_r, c_r, d_r, e_r, f_r, g_r, h_r;

    // 16-word rolling message schedule buffer
    reg [31:0] w_mem [0:15];

    // Control
    reg        busy;
    reg [6:0]  round;

    // ------------------------------------------------------------------------
    // Functions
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

    function [31:0] bsig0;
        input [31:0] x;
        begin
            bsig0 = rotr(x, 2) ^ rotr(x, 13) ^ rotr(x, 22);
        end
    endfunction

    function [31:0] bsig1;
        input [31:0] x;
        begin
            bsig1 = rotr(x, 6) ^ rotr(x, 11) ^ rotr(x, 25);
        end
    endfunction

    function [31:0] ssig0;
        input [31:0] x;
        begin
            ssig0 = rotr(x, 7) ^ rotr(x, 18) ^ (x >> 3);
        end
    endfunction

    function [31:0] ssig1;
        input [31:0] x;
        begin
            ssig1 = rotr(x, 17) ^ rotr(x, 19) ^ (x >> 10);
        end
    endfunction

    function [31:0] k_const;
        input [5:0] idx;
        begin
            case (idx)
                6'd0:  k_const = 32'h428a2f98;  6'd1:  k_const = 32'h71374491;
                6'd2:  k_const = 32'hb5c0fbcf;  6'd3:  k_const = 32'he9b5dba5;
                6'd4:  k_const = 32'h3956c25b;  6'd5:  k_const = 32'h59f111f1;
                6'd6:  k_const = 32'h923f82a4;  6'd7:  k_const = 32'hab1c5ed5;
                6'd8:  k_const = 32'hd807aa98;  6'd9:  k_const = 32'h12835b01;
                6'd10: k_const = 32'h243185be;  6'd11: k_const = 32'h550c7dc3;
                6'd12: k_const = 32'h72be5d74;  6'd13: k_const = 32'h80deb1fe;
                6'd14: k_const = 32'h9bdc06a7;  6'd15: k_const = 32'hc19bf174;
                6'd16: k_const = 32'he49b69c1;  6'd17: k_const = 32'hefbe4786;
                6'd18: k_const = 32'h0fc19dc6;  6'd19: k_const = 32'h240ca1cc;
                6'd20: k_const = 32'h2de92c6f;  6'd21: k_const = 32'h4a7484aa;
                6'd22: k_const = 32'h5cb0a9dc;  6'd23: k_const = 32'h76f988da;
                6'd24: k_const = 32'h983e5152;  6'd25: k_const = 32'ha831c66d;
                6'd26: k_const = 32'hb00327c8;  6'd27: k_const = 32'hbf597fc7;
                6'd28: k_const = 32'hc6e00bf3;  6'd29: k_const = 32'hd5a79147;
                6'd30: k_const = 32'h06ca6351;  6'd31: k_const = 32'h14292967;
                6'd32: k_const = 32'h27b70a85;  6'd33: k_const = 32'h2e1b2138;
                6'd34: k_const = 32'h4d2c6dfc;  6'd35: k_const = 32'h53380d13;
                6'd36: k_const = 32'h650a7354;  6'd37: k_const = 32'h766a0abb;
                6'd38: k_const = 32'h81c2c92e;  6'd39: k_const = 32'h92722c85;
                6'd40: k_const = 32'ha2bfe8a1;  6'd41: k_const = 32'ha81a664b;
                6'd42: k_const = 32'hc24b8b70;  6'd43: k_const = 32'hc76c51a3;
                6'd44: k_const = 32'hd192e819;  6'd45: k_const = 32'hd6990624;
                6'd46: k_const = 32'hf40e3585;  6'd47: k_const = 32'h106aa070;
                6'd48: k_const = 32'h19a4c116;  6'd49: k_const = 32'h1e376c08;
                6'd50: k_const = 32'h2748774c;  6'd51: k_const = 32'h34b0bcb5;
                6'd52: k_const = 32'h391c0cb3;  6'd53: k_const = 32'h4ed8aa4a;
                6'd54: k_const = 32'h5b9cca4f;  6'd55: k_const = 32'h682e6ff3;
                6'd56: k_const = 32'h748f82ee;  6'd57: k_const = 32'h78a5636f;
                6'd58: k_const = 32'h84c87814;  6'd59: k_const = 32'h8cc70208;
                6'd60: k_const = 32'h90befffa;  6'd61: k_const = 32'ha4506ceb;
                6'd62: k_const = 32'hbef9a3f7;  6'd63: k_const = 32'hc67178f2;
                default: k_const = 32'h00000000;
            endcase
        end
    endfunction

    // ------------------------------------------------------------------------
    // Combinational round datapath
    // ------------------------------------------------------------------------
    wire [3:0] idx_m2  = round[3:0] - 4'd2;
    wire [3:0] idx_m7  = round[3:0] - 4'd7;
    wire [3:0] idx_m15 = round[3:0] - 4'd15;
    wire [3:0] idx_m16 = round[3:0];

    wire [31:0] w_new;
    wire [31:0] w_cur;
    wire [31:0] k_cur;
    wire [31:0] temp1;
    wire [31:0] temp2;

    wire [31:0] a_nxt, b_nxt, c_nxt, d_nxt, e_nxt, f_nxt, g_nxt, h_nxt;

    assign w_new = ssig1(w_mem[idx_m2]) + w_mem[idx_m7] + ssig0(w_mem[idx_m15]) + w_mem[idx_m16];
    assign w_cur = (round < 7'd16) ? w_mem[round[3:0]] : w_new;
    assign k_cur = k_const(round[5:0]);

    assign temp1 = h_r + bsig1(e_r) + ch(e_r, f_r, g_r) + k_cur + w_cur;
    assign temp2 = bsig0(a_r) + maj(a_r, b_r, c_r);

    assign a_nxt = temp1 + temp2;
    assign b_nxt = a_r;
    assign c_nxt = b_r;
    assign d_nxt = c_r;
    assign e_nxt = d_r + temp1;
    assign f_nxt = e_r;
    assign g_nxt = f_r;
    assign h_nxt = g_r;

    // ------------------------------------------------------------------------
    // Sequential logic
    // ------------------------------------------------------------------------
    always @(posedge clk or posedge rst) begin
        if (rst) begin
            a_r   <= 32'd0;
            b_r   <= 32'd0;
            c_r   <= 32'd0;
            d_r   <= 32'd0;
            e_r   <= 32'd0;
            f_r   <= 32'd0;
            g_r   <= 32'd0;
            h_r   <= 32'd0;
            round <= 7'd0;
            busy  <= 1'b0;
            h     <= 256'd0;
            done  <= 1'b0;

            w_mem[0]  <= 32'd0; w_mem[1]  <= 32'd0; w_mem[2]  <= 32'd0; w_mem[3]  <= 32'd0;
            w_mem[4]  <= 32'd0; w_mem[5]  <= 32'd0; w_mem[6]  <= 32'd0; w_mem[7]  <= 32'd0;
            w_mem[8]  <= 32'd0; w_mem[9]  <= 32'd0; w_mem[10] <= 32'd0; w_mem[11] <= 32'd0;
            w_mem[12] <= 32'd0; w_mem[13] <= 32'd0; w_mem[14] <= 32'd0; w_mem[15] <= 32'd0;
        end else begin
            if (start && !busy) begin
                // Load 512-bit input block into the initial message schedule words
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

                // Initialize working variables
                a_r   <= H0_INIT;
                b_r   <= H1_INIT;
                c_r   <= H2_INIT;
                d_r   <= H3_INIT;
                e_r   <= H4_INIT;
                f_r   <= H5_INIT;
                g_r   <= H6_INIT;
                h_r   <= H7_INIT;

                round <= 7'd0;
                busy  <= 1'b1;
                done  <= 1'b0;
            end else if (busy) begin
                // Update rolling message schedule for rounds 16..63
                if (round >= 7'd16) begin
                    w_mem[idx_m16] <= w_new;
                end

                // Execute one SHA-256 round
                a_r <= a_nxt;
                b_r <= b_nxt;
                c_r <= c_nxt;
                d_r <= d_nxt;
                e_r <= e_nxt;
                f_r <= f_nxt;
                g_r <= g_nxt;
                h_r <= h_nxt;

                // Finalize after round 63
                if (round == 7'd63) begin
                    h <= {
                        H0_INIT + a_nxt,
                        H1_INIT + b_nxt,
                        H2_INIT + c_nxt,
                        H3_INIT + d_nxt,
                        H4_INIT + e_nxt,
                        H5_INIT + f_nxt,
                        H6_INIT + g_nxt,
                        H7_INIT + h_nxt
                    };
                    done  <= 1'b1;
                    busy  <= 1'b0;
                    round <= 7'd0;
                end else begin
                    round <= round + 7'd1;
                    done  <= 1'b0;
                end
            end else begin
                // Hold outputs when idle
                done <= done;
            end
        end
    end

endmodule