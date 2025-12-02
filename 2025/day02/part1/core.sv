module core #(
    parameter int N = 9,    // max digits - 1 (IDs < 10^(N+1))
    parameter int K = 64    // IDs evaluated per clock
) (
    input  logic        clk,
    input  logic        rst,
    input  logic        valid,
    input  logic [63:0] base,
    input  logic [63:0] last,
    output logic [63:0] count
);
    function automatic logic is_bad(input logic [63:0] n);
        logic [3:0]  dg [0:11];
        logic [39:0] t;
        integer      l, h, i;
        logic        ok;

        t = n[39:0];
        for (i = 0; i < 12; i = i + 1) begin
            dg[i] = 4'(t % 40'd10);
            t     = t / 40'd10;
        end
        l = 1;
        for (i = 1; i < 12; i = i + 1)
            if (dg[i] != 4'd0) l = i + 1;

        is_bad = 1'b0;
        if (n != 64'd0 && (l % 2) == 0) begin
            h  = l / 2;
            ok = 1'b1;
            for (i = 0; i < 6; i = i + 1)
                if (i < h && dg[i] != dg[i+h]) ok = 1'b0;
            is_bad = ok;
        end
    endfunction

    logic [63:0] sum;

    always_comb begin
        logic [63:0] n;
        sum = 64'd0;
        for (int lane = 0; lane < K; lane = lane + 1) begin
            n = base + 64'(lane);
            if (n <= last && is_bad(n)) sum = sum + n;
        end
    end

    always_ff @(posedge clk) begin
        if (rst) count <= 64'd0;
        else if (valid) count <= count + sum;
    end
endmodule
