module top #(
    parameter int W = 139
) (
    input  logic        clk,
    input  logic        rst,
    input  logic        valid,
    input  logic        row_in [0:W-1],
    output logic [31:0] count
);
    logic [W-1:0] row_p;

    genvar gi;
    generate
        for (gi = 0; gi < W; gi = gi + 1) begin : pack
            assign row_p[gi] = row_in[gi];
        end
    endgenerate

    core #(.W(W)) u_core (
        .clk(clk), .rst(rst), .valid(valid),
        .row_in(row_p), .count(count)
    );
endmodule
