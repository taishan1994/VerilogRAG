module smart_door_lock (
    input        clk,
    input        rst,
    input  [3:0] pass,
    input        unlock,
    output reg   open,
    output reg   error
);

    // Preset password
    localparam [3:0] PRESET_PASS = 4'b1010;

    // Counts consecutive incorrect attempts: 0 to 3
    reg [1:0] wrong_count;

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            open       <= 1'b0;
            error      <= 1'b0;
            wrong_count <= 2'd0;
        end else begin
            // Default output behavior
            open <= 1'b0;

            // Process an unlock request only when not already in error state
            if (!error && unlock) begin
                if (pass == PRESET_PASS) begin
                    // Correct password: unlock door and clear wrong attempt counter
                    open        <= 1'b1;
                    wrong_count <= 2'd0;
                end else begin
                    // Incorrect password: increment consecutive wrong attempts
                    if (wrong_count == 2'd2) begin
                        wrong_count <= 2'd3;
                        error       <= 1'b1;   // Trigger error on third incorrect attempt
                    end else begin
                        wrong_count <= wrong_count + 2'd1;
                    end
                end
            end
        end
    end

endmodule