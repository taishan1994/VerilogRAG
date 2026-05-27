module gray_counter_4bit (
    input        clk,
    input        rst,
    input        en,
    output [3:0] q
);

    // Internal 4-bit binary count register
    reg [3:0] count;

    // Binary counter with asynchronous active-high reset
    always @(posedge clk or posedge rst) begin
        if (rst)
            count <= 4'b0000;
        else if (en)
            count <= count + 4'b0001;
        else
            count <= count;
    end

    // Convert binary count to Gray code
    assign q = count ^ (count >> 1);

endmodule