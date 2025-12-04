module top #(
    parameter int W = 139,
    parameter int H = 139
) (
    input  logic        clk,
    input  logic        rst,
    input  logic        load,
    input  logic        start,
    input  logic        row_in [0:W-1],
    output logic [31:0] count,
    output logic        done
);
    logic [W-1:0] row_p;

    genvar gi;
    generate
        for (gi = 0; gi < W; gi = gi + 1) begin : pack
            assign row_p[gi] = row_in[gi];
        end
    endgenerate

    core #(.W(W), .H(H)) u_core (
        .clk(clk), .rst(rst), .load(load), .start(start),
        .row_in(row_p), .count(count), .done(done)
    );
endmodule
