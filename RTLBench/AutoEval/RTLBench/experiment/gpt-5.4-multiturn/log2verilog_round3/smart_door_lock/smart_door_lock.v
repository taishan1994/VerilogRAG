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

    // Counts consecutive incorrect attempts:
    // 0 = no recent failures
    // 1 = one consecutive failure
    // 2 = two consecutive failures
    // 3 = three or more consecutive failures (error state)
    reg [1:0] fail_count;

    // Sequential logic:
    // - Count incorrect unlock attempts
    // - Clear the counter on a correct password
    // - Hold the error state after 3 failures until a correct password or reset
    always @(posedge clk or posedge rst) begin
        if (rst) begin
            fail_count <= 2'd0;
        end else begin
            if (unlock) begin
                if (pass == PASSWORD) begin
                    // Correct password clears failure history
                    fail_count <= 2'd0;
                end else begin
                    // Incorrect password increments the consecutive failure counter
                    if (fail_count < 2'd3)
                        fail_count <= fail_count + 2'd1;
                    else
                        fail_count <= 2'd3;
                end
            end
        end
    end

    // Combinational outputs:
    // - open asserts whenever an unlock request is made with the correct password
    // - error asserts after three consecutive incorrect attempts
    //   and is cleared by reset or by a correct password on the next clock
    always @(*) begin
        open  = 1'b0;
        error = 1'b0;

        if (!rst) begin
            if (unlock && (pass == PASSWORD))
                open = 1'b1;

            if (fail_count == 2'd3)
                error = 1'b1;
        end
    end

endmodule