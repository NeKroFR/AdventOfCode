module top #(
    parameter int M = 10,
    parameter int K = 13,
    parameter int BP = 16
) (
    input  logic          clk,
    input  logic          rst,
    input  logic          load_t,
    input  logic [8:0]    jolt,
    input  logic [3:0]    jidx,
    input  logic          load_b,
    input  logic [M-1:0]  bmask,
    input  logic [3:0]    bidx,
    input  logic          start,
    output logic [31:0]   answer,
    output logic          done
);
    core #(.M(M), .K(K), .BP(BP)) u_core (
        .clk(clk), .rst(rst),
        .load_t(load_t), .jolt(jolt), .jidx(jidx),
        .load_b(load_b), .bmask(bmask), .bidx(bidx),
        .start(start), .answer(answer), .done(done)
    );
endmodule
