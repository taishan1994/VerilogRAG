module smart_door_lock (
    input        clk,
    input        rst,
    input  [3:0] pass,
    input        unlock,
    output       open,
    output reg   error
);

    // Preset password
    localparam [3:0] PRESET_PASS = 4'b1010;

    // Counts consecutive incorrect unlock attempts:
    // 0 = no recent wrong attempt
    // 1 = one consecutive wrong attempt
    // 2 = two consecutive wrong attempts
    reg [1:0] wrong_count;

    // Open should assert whenever a valid unlock request is made
    // with the correct password, unless the lock is already in error state.
    assign open = unlock && (pass == PRESET_PASS) && !error;

    // Track consecutive wrong attempts and latch error after 3 failures.
    always @(posedge clk or posedge rst) begin
        if (rst) begin
            wrong_count <= 2'd0;
            error       <= 1'b0;
        end else begin
            // Once error is asserted, keep it set until reset.
            if (!error) begin
                if (unlock) begin
                    if (pass == PRESET_PASS) begin
                        // Correct password clears the consecutive error counter.
                        wrong_count <= 2'd0;
                    end else begin
                        // Incorrect password increments the consecutive error counter.
                        if (wrong_count == 2'd2) begin
                            // Third consecutive incorrect attempt triggers error.
                            wrong_count <= 2'd2;
                            error       <= 1'b1;
                        end else begin
                            wrong_count <= wrong_count + 2'd1;
                        end
                    end
                end
            end
        end
    end

endmodule