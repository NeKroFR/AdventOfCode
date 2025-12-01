module core #(
    parameter int LANES = 64,
    parameter int INIT  = 50
) (
    input  logic                clk,
    input  logic                rst,
    input  logic                valid,
    input  logic [LANES*10-1:0] dst,
    input  logic [LANES-1:0]    dir,
    input  logic [LANES-1:0]    mask,
    output logic [31:0]         count
);
    logic [6:0] p, q, nw;
    logic [7:0] full, eff, s;
    logic [31:0] c, cc, extra;  // extra = zero crossings inside one move

    always_comb begin
        q  = p;
        cc = c;
        full  = 8'd0;
        eff   = 8'd0;
        s     = 8'd0;
        nw    = 7'd0;
        extra = 32'd0;
        // apply every move of the batch in order, carrying p and c forward
        for (int i = 0; i < LANES; i++) begin
            if (mask[i]) begin
                full = 8'(dst[i*10 +: 10] / 100);  // whole turns
                eff  = 8'(dst[i*10 +: 10] % 100);  // steps after those turns
                s    = {1'b0, q} + {1'b0, eff};
                if (dir[i]) begin
                    nw    = (s >= 8'd100) ? 7'(s - 8'd100) : 7'(s);
                    extra = (s >= 8'd100) ? 32'd1 : 32'd0;
                end else begin
                    nw    = (q < eff) ? 7'(q + 7'd100 - eff) : 7'(q - eff);
                    extra = (q != 7'd0 && eff >= q) ? 32'd1 : 32'd0;
                end
                cc = cc + 32'(full) + extra;
                q  = nw;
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
