module smart_door_lock (
    input        clk,
    input        rst,
    input  [3:0] pass,
    input        unlock,
    output       open,
    output reg   error
);

    // Preset password for unlocking
    localparam [3:0] PRESET_PASS = 4'b1010;

    // Counts consecutive incorrect unlock attempts: 0, 1, 2, 3
    reg [1:0] wrong_count;

    // Previous value of unlock, used for rising-edge detection
    reg unlock_d;

    wire unlock_pulse;
    wire pass_match;

    assign pass_match   = (pass == PRESET_PASS);
    assign unlock_pulse = unlock & ~unlock_d;

    // Open the door whenever a valid unlock request is present
    // and the controller is not in the error state.
    assign open = unlock & pass_match & ~error;

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            wrong_count <= 2'd0;
            error       <= 1'b0;
            unlock_d    <= 1'b0;
        end else begin
            // Register unlock for edge detection
            unlock_d <= unlock;

            // Once error is asserted, it remains set until reset
            if (!error) begin
                // Count one attempt per unlock rising edge
                if (unlock_pulse) begin
                    if (pass_match) begin
                        // Correct password clears consecutive wrong-attempt counter
                        wrong_count <= 2'd0;
                    end else begin
                        // Third consecutive incorrect attempt triggers error
                        if (wrong_count == 2'd2) begin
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