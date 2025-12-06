module top #(
    parameter int ROWS  = 4,
    parameter int LANES = 8
) (
    input  logic                      clk,
    input  logic                      rst,
    input  logic                      valid,
    input  logic [3:0]                dig [0:ROWS*LANES-1],
    input  logic [ROWS*LANES-1:0]     isdig,
    input  logic [LANES*2-1:0]        op,
    output logic [63:0]               total
);
    logic [ROWS*LANES*4-1:0] dig_p;

    genvar gi;
    generate
        for (gi = 0; gi < ROWS*LANES; gi = gi + 1) begin : pack
            assign dig_p[gi*4 +: 4] = dig[gi];
        end
    endgenerate

    core #(.ROWS(ROWS), .LANES(LANES)) u_core (
        .clk(clk), .rst(rst), .valid(valid),
        .dig(dig_p), .isdig(isdig), .op(op), .total(total)
    );
endmodule
