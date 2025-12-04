// held in registers, one removal round per clock
module core #(
    parameter int W = 139,
    parameter int H = 139
) (
    input  logic         clk,
    input  logic         rst,
    input  logic         load,
    input  logic         start,
    input  logic [W-1:0] row_in,
    output logic [31:0]  count,
    output logic         done
);
    localparam int N = H * W;
    logic [N-1:0] g;  // whole grid, one bit per cell
    logic [N-1:0] gn;
    logic         any;  // this round removed at least one roll
    int           add;  // rolls removed this round
    int           rowi;
    // LOAD: accept one row per clock, RUN: one removal round per clock,
    // FIN: hold `done` high
    typedef enum logic [1:0] {LOAD, RUN, FIN} st_t;
    st_t  st;

    // One removal round: clear every roll with fewer than four neighbours
    always_comb begin
        gn  = g;
        any = 0;
        add = 0;
        for (int i = 0; i < H; i = i + 1) begin
            for (int j = 0; j < W; j = j + 1) begin
                logic [3:0] n;
                n = 0;
                if (g[i*W + j]) begin
                    // count occupied cells in the 3x3 neighbourhood
                    for (int di = -1; di <= 1; di = di + 1) begin
                        for (int dj = -1; dj <= 1; dj = dj + 1) begin
                            if (!(di == 0 && dj == 0) &&
                                i+di >= 0 && i+di < H &&
                                j+dj >= 0 && j+dj < W)
                                n = n + g[(i+di)*W + (j+dj)];
                        end
                    end
                    if (n < 4) begin
                        any = 1;
                        add = add + 1;
                        gn[i*W + j] = 1'b0;
                    end
                end
            end
        end
    end

    always_ff @(posedge clk) begin
        if (rst) begin
            count <= 0;
            rowi  <= 0;
            st    <= LOAD;
            done  <= 0;
            g     <= 0;
        end else begin
            case (st)
                LOAD: begin
                    if (load && rowi < H) begin
                        g[rowi*W +: W] <= row_in;
                        rowi <= rowi + 1;
                    end
                    if (start) st <= RUN;
                end
                RUN: begin
                    // one round per clock until nothing can be removed
                    if (any) begin
                        count <= count + 32'(add);
                        g     <= gn;
                    end else begin
                        st   <= FIN;
                        done <= 1;
                    end
                end
                FIN: done <= 1;
                default: st <= LOAD;
            endcase
        end
    end
endmodule
