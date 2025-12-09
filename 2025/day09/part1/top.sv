module top #(
    parameter int N = 496,
    parameter int P = 128,
    parameter int L = 8
) (
    input  logic          clk,
    input  logic          rst,
    input  logic          load,
    input  logic [16:0]   x [0:L-1],
    input  logic [16:0]   y [0:L-1],
    input  logic          start,
    output logic [63:0]   answer,
    output logic          done
);
    logic [L*17-1:0] xp, yp;

    genvar gi;
    generate
        for (gi = 0; gi < L; gi = gi + 1) begin : pack
            assign xp[gi*17 +: 17] = x[gi];
            assign yp[gi*17 +: 17] = y[gi];
        end
    endgenerate

    core #(.N(N), .P(P), .L(L)) u_core (
        .clk(clk), .rst(rst), .load(load),
        .x(xp), .y(yp), .start(start),
        .answer(answer), .done(done)
    );
endmodule
