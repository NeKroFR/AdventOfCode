module core #(
    parameter int W = 139
) (
    input  logic         clk,
    input  logic         rst,
    input  logic         valid,
    input  logic [W-1:0] row_in,  // bit j = cell in column j is a roll
    output logic [31:0]  count
);
    logic [W-1:0] r2, r1;  // rows r-2 and r-1

    function automatic logic [15:0] score();
        int s;
        s = 0;
        for (int k = 0; k < W; k = k + 1) begin
            if (r1[k]) begin
                int n;
                n = 0;
                for (int dc = -1; dc <= 1; dc = dc + 1) begin
                    int c;
                    c = k + dc;
                    if (c >= 0 && c < W)
                        n = n + r2[c] + r1[c] + row_in[c];
                end
                n = n - r1[k];  // drop the centre itself
                if (n < 4) s = s + 1;
            end
        end
        score = 16'(s);
    endfunction

    always_ff @(posedge clk) begin
        if (rst) begin
            count <= 0;
            r2    <= 0;
            r1    <= 0;
        end else if (valid) begin
            count <= count + 32'(score());
            r1    <= row_in;
            r2    <= r1;
        end
    end
endmodule
