// Greedy window selection (O(K*L)) keeps every loop bound constant so the
// whole thing is plain synthesizable RTL, digits arrive as a packed bus
module core #(
    parameter int L = 100,
    parameter int K = 12
) (
    input  logic           clk,
    input  logic           rst,
    input  logic           valid,
    input  logic [L*4-1:0] line,
    input  logic [15:0]    len,
    output logic [63:0]    count
);
    logic [3:0] lu [0:L-1];

    genvar gi;
    generate
        for (gi = 0; gi < L; gi = gi + 1) begin : dl
            assign lu[gi] = line[gi*4 +: 4];
        end
    endgenerate

    function automatic logic [63:0] line_value(input integer n);
        integer      pos, bidx, t, i;
        logic [3:0]  bestd;
        logic [63:0] v;

        v   = 64'd0;
        pos = 0;
        // Each step picks the largest digit that still leaves enough for the rest
        for (t = 0; t < K; t = t + 1) begin
            bestd = 4'd0;
            bidx  = pos;
            for (i = 0; i < L; i = i + 1)
                if (i >= pos && i <= (n - (K - t)) && lu[i] > bestd) begin
                    bestd = lu[i];
                    bidx  = i;
                end
            v   = v * 64'd10 + bestd;
            pos = bidx + 1;
        end
        line_value = v;
    endfunction

    always_ff @(posedge clk) begin
        if (rst) count <= 64'd0;
        else if (valid) count <= count + line_value(len);
    end
endmodule
