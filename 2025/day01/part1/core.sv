module core #(
    parameter int LANES = 64,  // moves consumed per clock
    parameter int INIT  = 50
) (
    input  logic                clk,
    input  logic                rst,
    input  logic                valid,
    input  logic [LANES*10-1:0] dst,   // packed: token i = dst[i*10 +: 10]
    input  logic [LANES-1:0]    dir,   // 1 = right, 0 = left
    input  logic [LANES-1:0]    mask,  // 1 = this lane holds a real move
    output logic [31:0]         count
);
    logic [6:0] p, q, d;
    logic [7:0] s;
    logic [31:0] c, cc;

    always_comb begin
        q  = p;
        cc = c;
        d  = 7'd0;
        s  = 8'd0;
        for (int i = 0; i < LANES; i++) begin
            if (mask[i]) begin
                d = dir[i] ? 7'(dst[i*10 +: 10] % 100)
                           : 7'((100 - (dst[i*10 +: 10] % 100)) % 100);
                s = {1'b0, q} + {1'b0, d};
                q = (s >= 8'd100) ? 7'(s - 8'd100) : 7'(s);
                if (q == 7'd0) cc = cc + 32'd1;
            end
        end
    end

    always_ff @(posedge clk) begin
        if (rst) begin
            p <= 7'(INIT);
            c <= 32'd0;
        end else if (valid) begin
            p <= q;
            c <= cc;
        end
    end

    assign count = c;
endmodule
