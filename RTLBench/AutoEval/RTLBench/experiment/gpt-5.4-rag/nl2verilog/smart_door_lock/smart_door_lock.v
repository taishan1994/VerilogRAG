module smart_door_lock (
    input        clk,
    input        rst,
    input  [3:0] pass,
    input        unlock,
    output reg   open,
    output reg   error
);

    // Preset password
    localparam [3:0] PASSWORD = 4'b1010;

    // Counts consecutive incorrect unlock attempts
    reg [1:0] fail_count;

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            open      <= 1'b0;
            error     <= 1'b0;
            fail_count <= 2'd0;
        end else begin
            // Default: open is a one-cycle pulse on successful unlock
            open <= 1'b0;

            // Ignore unlock attempts once error is asserted, until reset
            if (!error) begin
                if (unlock) begin
                    if (pass == PASSWORD) begin
                        open       <= 1'b1;
                        fail_count <= 2'd0;   // clear consecutive failure count
                    end else begin
                        if (fail_count == 2'd2) begin
                            fail_count <= 2'd3;
                            error      <= 1'b1; // third consecutive incorrect attempt
                        end else begin
                            fail_count <= fail_count + 2'd1;
                        end
                    end
                end
            end
        end
    end

endmodule