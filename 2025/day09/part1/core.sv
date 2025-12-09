module core #(
    parameter int N = 496,  // red tiles
    parameter int P = 128,  // pairs evaluated per clock
    parameter int L = 8     // tiles loaded per clock
) (
    input  logic          clk,
    input  logic          rst,
    input  logic          load,
    input  logic [L*17-1:0] x,
    input  logic [L*17-1:0] y,
    input  logic          start,
    output logic [63:0]   answer,
    output logic          done
);
    logic [16:0] xs [0:N-1];
    logic [16:0] ys [0:N-1];

    typedef enum logic [1:0] {IDLE, SCAN, FIN} st_t;
    st_t st;

    integer li;
    integer ii, jj;
    logic [16:0] xi, yi;

    logic [63:0] best;
    logic [63:0] cmax;
    logic [63:0] area;

    always_comb begin
        xi = xs[ii];
        yi = ys[ii];
    end

    // widest rectangle in this chunk of pairs
    always_comb begin
        logic [63:0] a, b;
        integer      idx;
        cmax = 64'd0;
        a = 64'd0;
        b = 64'd0;
        for (int s = 0; s < P; s = s + 1) begin
            idx = jj + s;
            if (idx <= N-1) begin
                a = (xi > xs[idx] ? xi - xs[idx] : xs[idx] - xi) + 64'd1;
                b = (yi > ys[idx] ? yi - ys[idx] : ys[idx] - yi) + 64'd1;
                if (a * b > cmax) cmax = a * b;
            end
        end
    end

    always_ff @(posedge clk) begin
        if (rst) begin
            st   <= IDLE;
            li   <= 0;
            done <= 1'b0;
            best <= 64'd0;
        end else begin
            if (load) begin
                for (int s = 0; s < L; s = s + 1)
                    if (li + s < N) begin
                        xs[li+s] <= x[s*17 +: 17];
                        ys[li+s] <= y[s*17 +: 17];
                    end
                li <= li + L;
            end

            case (st)
                IDLE: if (start) begin
                    ii <= 0;
                    jj <= 1;
                    st <= SCAN;
                end
                SCAN: begin
                    if (cmax > best) best <= cmax;
                    if (jj + P >= N) begin
                        if (ii == N-2) st <= FIN;
                        else begin
                            ii <= ii + 1;
                            jj <= ii + 2;
                        end
                    end else jj <= jj + P;
                end
                FIN: begin
                    answer <= best;
                    done   <= 1'b1;
                    st     <= IDLE;
                end
                default: st <= IDLE;
            endcase
        end
    end
endmodule
