module smart_door_lock (
    input            clk,
    input            rst,
    input      [3:0] pass,
    input            unlock,
    output reg       open,
    output reg       error
);

    // Preset 4-bit password
    localparam [3:0] PASSWORD = 4'b1010;

    // Counts consecutive incorrect unlock attempts:
    // 0, 1, 2, 3(=three or more failures)
    reg [1:0] fail_count;

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            open      <= 1'b0;
            error     <= 1'b0;
            fail_count <= 2'd0;
        end else begin
            // Default outputs for each clock cycle
            open <= 1'b0;

            if (unlock) begin
                // An unlock request is active on this clock
                if (pass == PASSWORD) begin
                    // Correct password: open the lock and clear failure history
                    open       <= 1'b1;
                    error      <= 1'b0;
                    fail_count <= 2'd0;
                end else begin
                    // Incorrect password: keep lock closed and count the failure
                    open <= 1'b0;

                    if (fail_count == 2'd2) begin
                        // Third consecutive incorrect attempt triggers error
                        fail_count <= 2'd3;
                        error      <= 1'b1;
                    end else if (fail_count < 2'd3) begin
                        fail_count <= fail_count + 2'd1;
                        error      <= 1'b0;
                    end else begin
                        // Stay in error state after three or more failures
                        fail_count <= 2'd3;
                        error      <= 1'b1;
                    end
                end
            end
        end
    end

endmodule