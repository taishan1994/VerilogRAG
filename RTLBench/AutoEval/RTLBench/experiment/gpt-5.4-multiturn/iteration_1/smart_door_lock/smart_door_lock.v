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

    // Number of consecutive failed unlock attempts
    reg [1:0] fail_count;

    // Delayed copy of unlock for rising-edge detection
    reg unlock_d;

    // Combinational unlock indication:
    // whenever an unlock request is active and the password matches,
    // assert open immediately.
    always @(*) begin
        open = unlock && (pass == PASSWORD);
    end

    // Sequential logic for failed-attempt tracking and error generation
    always @(posedge clk or posedge rst) begin
        if (rst) begin
            fail_count <= 2'd0;
            error      <= 1'b0;
            unlock_d   <= 1'b0;
        end else begin
            // Save previous unlock value for request edge detection
            unlock_d <= unlock;

            // Count each unlock request once, on its rising edge
            if (unlock && !unlock_d) begin
                if (pass == PASSWORD) begin
                    // Correct password clears consecutive failure history
                    fail_count <= 2'd0;
                    error      <= 1'b0;
                end else begin
                    // Incorrect password increments consecutive failure count
                    if (fail_count == 2'd2) begin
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