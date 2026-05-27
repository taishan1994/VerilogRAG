module smart_door_lock (
    input            clk,
    input            rst,
    input      [3:0] pass,
    input            unlock,
    output reg       open,
    output reg       error
);

    // Preset 4-bit password
    localparam [3:0] PRESET_PASS = 4'b1010;

    // Counts consecutive incorrect attempts (0 to 3)
    reg [1:0] fail_count;

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            open       <= 1'b0;
            error      <= 1'b0;
            fail_count <= 2'b00;
        end else begin
            // Default: open is deasserted unless a valid unlock occurs this cycle
            open <= 1'b0;

            if (unlock) begin
                if (pass == PRESET_PASS) begin
                    // Correct password: unlock door and clear failure count
                    open       <= 1'b1;
                    fail_count <= 2'b00;
                    error      <= 1'b0;
                end else begin
                    // Incorrect password: increment failure count
                    if (fail_count == 2'd2) begin
                        // Third consecutive incorrect attempt triggers error
                        fail_count <= 2'd3;
                        error      <= 1'b1;
                    end else begin
                        fail_count <= fail_count + 2'd1;
                    end
                end
            end
        end
    end

endmodule