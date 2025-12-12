module top #(
    parameter int L = 8,
    parameter int K = 6
) (
    input  logic          clk,
    input  logic          rst,
    input  logic          load_s,
    input  logic [3:0]    sarea [0:K-1],
    input  logic          load_r,
    input  logic [L-1:0]  rvalid,
    input  logic [53:0]   rdata [0:L-1],
    input  logic          start,
    output logic [31:0]   answer,
    output logic          done
);
    logic [K*4-1:0]  sareap;
    logic [L*54-1:0] rdatap;

    genvar gi;
    generate
        for (gi = 0; gi < K; gi = gi + 1) begin : ps
            assign sareap[gi*4 +: 4] = sarea[gi];
        end
        for (gi = 0; gi < L; gi = gi + 1) begin : pr
            assign rdatap[gi*54 +: 54] = rdata[gi];
        end
    endgenerate

    core #(.L(L), .K(K)) u_core (
        .clk(clk), .rst(rst),
        .load_s(load_s), .sarea(sareap),
        .load_r(load_r), .rvalid(rvalid), .rdata(rdatap),
        .start(start), .answer(answer), .done(done)
    );
endmodule
