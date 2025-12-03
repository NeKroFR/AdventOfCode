// O(L) form: for each j the best i is the largest digit seen before j
module core #(
    parameter int L = 100
) (
    input  logic           clk,
    input  logic           rst,
    input  logic           valid,
    input  logic [L*4-1:0] line,  // packed digits, 4 bits each
    input  logic [15:0]    len,
    output logic [31:0]    count
);
    function automatic logic [31:0] line_value(input integer n);
        logic [31:0] best;
        integer      run;

        best = 0;
        run  = 0;
        for (int j = 0; j < L; j = j + 1) begin
            if (j < n) begin
                if (j > 0 && ((10 * run + line[j*4 +: 4]) > best))
                    best = 10 * run + line[j*4 +: 4];
                if (j == 0 || (line[j*4 +: 4] > run))
                    run = line[j*4 +: 4];
            end
        end
        line_value = best;
    endfunction

    always_ff @(posedge clk) begin
        if (rst) count <= 32'd0;
        else if (valid) count <= count + line_value(len);
    end
endmodule
