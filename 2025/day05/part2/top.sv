module top #(
    parameter int R = 187
) (
    input  logic        clk,
    input  logic        rst,
    input  logic        start,
    input  logic [15:0] n_r,
    input  logic [63:0] lo [0:R-1],
    input  logic [63:0] hi [0:R-1],
    output logic [63:0] total,
    output logic        done
);
    logic [R*64-1:0] lo_p;
    logic [R*64-1:0] hi_p;

    genvar gi;
    generate
        for (gi = 0; gi < R; gi = gi + 1) begin : pack_r
            assign lo_p[gi*64 +: 64] = lo[gi];
            assign hi_p[gi*64 +: 64] = hi[gi];
        end
    endgenerate

    core #(.R(R)) u_core (
        .clk(clk), .rst(rst), .start(start), .n_r(n_r),
        .lo(lo_p), .hi(hi_p), .total(total), .done(done)
    );
endmodule
