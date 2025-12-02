module top #(
    parameter int N = 9,
    parameter int K = 64
) (
    input  logic        clk,
    input  logic        rst,
    input  logic        valid,
    input  logic [63:0] base,
    input  logic [63:0] last,
    output logic [63:0] count
);
    core #(.N(N), .K(K)) u_core (
        .clk(clk), .rst(rst), .valid(valid),
        .base(base), .last(last), .count(count)
    );
endmodule
