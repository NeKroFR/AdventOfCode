module top #(
    parameter int W     = 141,
    parameter int LANES = 8
) (
    input  logic            clk,
    input  logic            rst,
    input  logic            valid,
    input  logic            row_in  [0:W*LANES-1],
    input  logic            beam_in [0:W*LANES-1],
    output logic [31:0]     count
);
    logic [W*LANES-1:0] row_p;
    logic [W*LANES-1:0] beam_p;

    genvar gi;
    generate
        for (gi = 0; gi < W*LANES; gi = gi + 1) begin : pack
            assign row_p[gi]  = row_in[gi];
            assign beam_p[gi] = beam_in[gi];
        end
    endgenerate

    core #(.W(W), .LANES(LANES)) u_core (
        .clk(clk), .rst(rst), .valid(valid),
        .row(row_p), .beam(beam_p), .count(count)
    );
endmodule
