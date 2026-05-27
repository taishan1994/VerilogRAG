module smart_door_lock (
    input        clk,
    input        rst,
    input  [3:0] pass,
    input        unlock,
    output reg   open,
    output reg   error
);

    // Preset password value
    localparam [3:0] PRESET_PASS = 4'b1010;

    // Counter for consecutive incorrect attempts
    // 0, 1, 2 are valid counts before lockout
    reg [1:0] wrong_count;

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            open        <= 1'b0;
            error       <= 1'b0;
            wrong_count <= 2'd0;
        end else begin
            // Default: open is a one-clock pulse on a successful unlock request
            open <= 1'b0;

            // Once error is asserted, keep it set until reset
            if (!error) begin
                if (unlock) begin
                    if (pass == PRESET_PASS) begin
                        // Correct password opens the door
                        // and clears the consecutive wrong-attempt counter
                        open        <= 1'b1;
                        wrong_count <= 2'd0;
                    end else begin
                        // Incorrect password increments the wrong-attempt counter
                        if (wrong_count == 2'd2) begin
                            // Third consecutive incorrect attempt triggers error
                            wrong_count <= 2'd3;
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