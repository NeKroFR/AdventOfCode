module core #(
    parameter int N = 496,  // red tiles
    parameter int P = 16,   // pairs evaluated per clock
    parameter int L = 8     // tiles loaded per clock
) (
    input  logic          clk,
    input  logic          rst,
    input  logic          load,
    input  logic [L*17-1:0] x,
    input  logic [L*17-1:0] y,
    input  logic          start,
    output logic [63:0]   answer,
    output logic        done
);
    logic [16:0] xs [0:N-1];
    logic [16:0] ys [0:N-1];

    // edge e runs from tile e to tile e+1 (wrapping), axis aligned
    logic [16:0] ef [0:N-1];  // fixed coordinate
    logic [16:0] ea [0:N-1];  // span start
    logic [16:0] eb [0:N-1];  // span end
    logic        ev [0:N-1];  // 1 = vertical edge

    typedef enum logic [1:0] {IDLE, SCAN, FIN} st_t;
    st_t st;

    integer li;
    integer ii, jj;
    logic [16:0] xi, yi;

    logic [63:0] best, cmax;

    always_comb begin
        xi = xs[ii];
        yi = ys[ii];
    end

    // static edge parameters, no muxing involved
    always_comb begin
        integer n;
        for (int e = 0; e < N; e = e + 1) begin
            n = (e == N-1) ? 0 : e + 1;
            if (xs[e] == xs[n]) begin
                ev[e] = 1'b1;
                ef[e] = xs[e];
                ea[e] = (ys[e] < ys[n]) ? ys[e] : ys[n];
                eb[e] = (ys[e] < ys[n]) ? ys[n] : ys[e];
            end else begin
                ev[e] = 1'b0;
                ef[e] = ys[e];
                ea[e] = (xs[e] < xs[n]) ? xs[e] : xs[n];
                eb[e] = (xs[e] < xs[n]) ? xs[n] : xs[e];
            end
        end
    end

    // widest rectangle in this chunk that no boundary edge crosses
    always_comb begin
        logic [16:0] l, r, t, b;
        logic [63:0] a, bb, ar;
        logic        ok;
        integer      idx;
        cmax = 64'd0;
        l  = '0;
        r  = '0;
        t  = '0;
        b  = '0;
        a  = 64'd0;
        bb = 64'd0;
        ar = 64'd0;
        ok = 1'b1;
        for (int s = 0; s < P; s = s + 1) begin
            idx = jj + s;
            if (idx <= N-1) begin
                l = (xi < xs[idx]) ? xi : xs[idx];
                r = (xi < xs[idx]) ? xs[idx] : xi;
                t = (yi < ys[idx]) ? yi : ys[idx];
                b = (yi < ys[idx]) ? ys[idx] : yi;
                a  = r - l + 64'd1;
                bb = b - t + 64'd1;
                ar = a * bb;
                // only pairs that could beat the current best need the test
                if (ar > cmax) begin
                    ok = 1'b1;
                    for (int e = 0; e < N; e = e + 1)
                        if (ok) begin
                            if (ev[e])
                                ok = !(l < ef[e] && ef[e] < r &&
                                       ea[e] < b && t < eb[e]);
                            else
                                ok = !(t < ef[e] && ef[e] < b &&
                                       ea[e] < r && l < eb[e]);
                        end
                    if (ok) cmax = ar;
                end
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
