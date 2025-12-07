module core #(
    parameter int W     = 141,  // grid width
    parameter int LANES = 8,    // rows consumed per clock
    parameter int CW    = 48    // bits per column count
) (
    input  logic               clk,
    input  logic               rst,
    input  logic               valid,
    input  logic [W*LANES-1:0] row,   // splitter mask, row k = row[k*W +: W]
    input  logic [W*LANES-1:0] beam,  // beam sources, row k
    output logic [63:0]        total
);
    logic [W*CW-1:0] ways;  // timelines arriving at the current row
    logic [W*CW-1:0] ways_n;
    logic [63:0]     sum;

    // Each column's timeline count is its own beam if the cell is empty, plus
    // the beams of its neighbours when those neighbours are splitters
    always_comb begin
        logic [W*CW-1:0] a, nx;
        logic [W-1:0]    rm, bm;
        logic [CW-1:0]   v;

        a = ways;
        for (int k = 0; k < LANES; k = k + 1) begin
            rm = row[k*W +: W];
            bm = beam[k*W +: W];
            for (int c = 0; c < W; c = c + 1)
                if (bm[c]) a[c*CW +: CW] = a[c*CW +: CW] + 1;
            nx = '0;
            for (int c = 0; c < W; c = c + 1) begin
                v = '0;
                if (!rm[c])                v = v + a[c*CW +: CW];
                if (c > 0     && rm[c-1])  v = v + a[(c-1)*CW +: CW];
                if (c < W-1   && rm[c+1])  v = v + a[(c+1)*CW +: CW];
                nx[c*CW +: CW] = v;
            end
            a = nx;
        end
        ways_n = a;

        sum = 64'd0;
        for (int c = 0; c < W; c = c + 1)
            sum = sum + 64'(ways[c*CW +: CW]);
    end

    always_ff @(posedge clk) begin
        if (rst) ways <= '0;
        else if (valid) ways <= ways_n;
    end

    assign total = sum;
endmodule
