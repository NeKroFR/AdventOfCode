module core #(
    parameter int W     = 141,  // grid width
    parameter int LANES = 8     // rows consumed per clock
) (
    input  logic               clk,
    input  logic               rst,
    input  logic               valid,
    input  logic [W*LANES-1:0] row,   // splitter mask, row k = row[k*W +: W]
    input  logic [W*LANES-1:0] beam,  // beam sources, row k
    output logic [31:0]        count
);
    logic [W-1:0] cur;      // columns with a beam on the current row
    logic [W-1:0] cur_n;
    logic [31:0]  count_n;

    // Beams enter a row, splitters turn them into left/right beams for the
    // next row, a splitter only counts once however many beams reach it
    always_comb begin
        logic [W-1:0] c, rm, bm, sp, nx;
        logic [31:0]  acc, add;

        c   = cur;
        acc = count;
        for (int k = 0; k < LANES; k = k + 1) begin
            rm  = row[k*W +: W];
            bm  = beam[k*W +: W];
            sp  = (c | bm) & rm;
            add = 32'd0;
            for (int j = 0; j < W; j = j + 1)
                if (sp[j]) add = add + 32'd1;
            nx  = ((c | bm) & ~rm) | (sp << 1) | (sp >> 1);
            acc = acc + add;
            c   = nx;
        end
        cur_n   = c;
        count_n = acc;
    end

    always_ff @(posedge clk) begin
        if (rst) begin
            cur   <= '0;
            count <= 32'd0;
        end else if (valid) begin
            cur   <= cur_n;
            count <= count_n;
        end
    end
endmodule
