module top #(
    parameter int N = 616,
    parameter int E = 1804,
    parameter int LP = 8
) (
    input  logic         clk,
    input  logic         rst,
    input  logic         load_n,
    input  logic [16:0]  nb [0:LP-1],
    input  logic         load_e,
    input  logic [9:0]   eb [0:LP-1],
    input  logic [9:0]   s0,
    input  logic [9:0]   s1,
    input  logic [9:0]   s2,
    input  logic [9:0]   dst,
    input  logic         start,
    output logic [63:0]  answer,
    output logic         done
);
    logic [LP*17-1:0] nbp;
    logic [LP*10-1:0] ebp;

    genvar gi;
    generate
        for (gi = 0; gi < LP; gi = gi + 1) begin : pack
            assign nbp[gi*17 +: 17] = nb[gi];
            assign ebp[gi*10 +: 10] = eb[gi];
        end
    endgenerate

    core #(.N(N), .E(E), .LP(LP)) u_core (
        .clk(clk), .rst(rst),
        .load_n(load_n), .nb(nbp),
        .load_e(load_e), .eb(ebp),
        .s0(s0), .s1(s1), .s2(s2), .dst(dst), .start(start),
        .answer(answer), .done(done)
    );
endmodule
