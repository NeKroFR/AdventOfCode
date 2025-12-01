module top #(
    parameter int LANES = 64,
    parameter int INIT  = 50
) (
    input  logic             clk,
    input  logic             rst,
    input  logic             valid,
    input  logic [9:0]       dst [0:LANES-1],
    input  logic [LANES-1:0] dir,
    input  logic [LANES-1:0] mask,
    output logic [31:0]      count
);
    logic [LANES*10-1:0] dst_p;

    genvar gi;
    generate
        for (gi = 0; gi < LANES; gi = gi + 1) begin : pack
            assign dst_p[gi*10 +: 10] = dst[gi];
        end
    endgenerate

    core #(.LANES(LANES), .INIT(INIT)) u_core (
        .clk(clk), .rst(rst), .valid(valid),
        .dst(dst_p), .dir(dir), .mask(mask), .count(count)
    );
endmodule
