module top #(
    parameter int M = 10,
    parameter int K = 13,
    parameter int P = 64
) (
    input  logic          clk,
    input  logic          rst,
    input  logic          load,
    input  logic [M-1:0]  lights,
    input  logic [4:0]    nbtn,
    input  logic          load_b,
    input  logic [M-1:0]  bmask,
    input  logic [3:0]    bidx,
    input  logic          start,
    output logic [31:0]   answer,
    output logic          done
);
    core #(.M(M), .K(K), .P(P)) u_core (
        .clk(clk), .rst(rst), .load(load), .lights(lights), .nbtn(nbtn),
        .load_b(load_b), .bmask(bmask), .bidx(bidx), .start(start),
        .answer(answer), .done(done)
    );
endmodule
