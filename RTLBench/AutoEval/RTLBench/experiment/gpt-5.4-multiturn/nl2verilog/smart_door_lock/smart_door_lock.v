module smart_door_lock (
    input              clk,
    input              rst,
    input      [3:0]   pass,
    input              unlock,
    output reg         open,
    output reg         error
);

    // Preset password
    localparam [3:0] PASSWORD = 4'b1010;

    // Counts consecutive incorrect attempts: 0 to 3
    reg [1:0] fail_count;

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            open      <= 1'b0;
            error     <= 1'b0;
            fail_count <= 2'b00;
        end else begin
            // Default output behavior
            open <= 1'b0;

            // Process an unlock request
            if (unlock) begin
                if (pass == PASSWORD) begin
                    // Correct password: unlock door and clear failed-attempt counter
                    open      <= 1'b1;
                    fail_count <= 2'b00;
                end else begin
                    // Incorrect password: increment failed-attempt counter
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