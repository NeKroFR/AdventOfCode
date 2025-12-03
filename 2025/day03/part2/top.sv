module top #(
    parameter int L = 100,
    parameter int K = 12
) (
    input  logic        clk,
    input  logic        rst,
    input  logic        valid,
    input  logic [3:0]  line [0:L-1],
    input  logic [15:0] len,
    output logic [63:0] count
);
    logic [L*4-1:0] line_p;

    genvar gi;
    generate
        for (gi = 0; gi < L; gi = gi + 1) begin : pack
            assign line_p[gi*4 +: 4] = line[gi];
        end
    endgenerate

    core #(.L(L), .K(K)) u_core (
        .clk(clk), .rst(rst), .valid(valid),
        .line(line_p), .len(len), .count(count)
    );
endmodule
