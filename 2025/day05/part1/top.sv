module top #(
    parameter int R     = 187,
    parameter int LANES = 32
) (
    input  logic             clk,
    input  logic             rst,
    input  logic             valid,
    input  logic [15:0]      n_r,
    input  logic [63:0]      lo [0:R-1],
    input  logic [63:0]      hi [0:R-1],
    input  logic [63:0]      id [0:LANES-1],
    input  logic [LANES-1:0] mask,
    output logic [31:0]      count
);
    logic [R*64-1:0]     lo_p;
    logic [R*64-1:0]     hi_p;
    logic [LANES*64-1:0] id_p;

    genvar gi;
    generate
        for (gi = 0; gi < R; gi = gi + 1) begin : pack_r
            assign lo_p[gi*64 +: 64] = lo[gi];
            assign hi_p[gi*64 +: 64] = hi[gi];
        end
        for (gi = 0; gi < LANES; gi = gi + 1) begin : pack_i
            assign id_p[gi*64 +: 64] = id[gi];
        end
    endgenerate

    core #(.R(R), .LANES(LANES)) u_core (
        .clk(clk), .rst(rst), .valid(valid), .n_r(n_r),
        .lo(lo_p), .hi(hi_p), .id(id_p), .mask(mask), .count(count)
    );
endmodule
