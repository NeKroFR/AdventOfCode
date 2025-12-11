// Counts paths from svr to out that visit both dac and fft, in either order.
// Three topological sweeps give the six segment counts, and the answer is the
// two orders added together.
module core #(
    parameter int N = 616,
    parameter int E = 1804,
    parameter int LP = 8        // nodes and edges loaded per clock
) (
    input  logic             clk,
    input  logic             rst,
    input  logic             load_n,
    input  logic [LP*17-1:0] nb,
    input  logic             load_e,
    input  logic [LP*10-1:0] eb,
    input  logic [9:0]       s0,
    input  logic [9:0]       s1,
    input  logic [9:0]       s2,
    input  logic [9:0]       dst,
    input  logic             start,
    output logic [63:0]      answer,
    output logic             done
);
    logic [10:0] ost  [0:N-1];
    logic [5:0]  ocn  [0:N-1];
    logic [9:0]  etg  [0:E-1];
    logic [5:0]  ind0 [0:N-1];
    logic [5:0]  ind  [0:N-1];
    logic [63:0] w    [0:N-1];
    logic [9:0]  q    [0:N-1];

    typedef enum logic [2:0] {IDLE, INIT, RUN, FIN} st_t;
    st_t st;

    logic [9:0]  qh, qt;
    logic [9:0]  s0r, s1r, s2r, dst_r;
    logic [1:0]  ph;
    logic [63:0] a1, a2, d0, b1, d1, c1, d2;
    logic [9:0]  u, v0, v1;
    logic [10:0] e, eend;
    logic [63:0] wu;
    logic        vok;
    integer      ic, lbase, ebase, iidx;

    always_ff @(posedge clk) begin
        if (rst) begin
            st   <= IDLE;
            done <= 1'b0;
            qh   = 10'd0;
            qt   = 10'd0;
            e    = 11'd0;
            eend = 11'd0;
            ic   = 0;
            lbase = 0;
            ebase = 0;
            for (int n = 0; n < N; n = n + 1) begin
                ind0[n] = 6'd0;
                ind[n]  = 6'd0;
                w[n]    = 64'd0;
            end
        end else begin
            if (load_n) begin
                for (int s = 0; s < LP; s = s + 1)
                    if (lbase + s < N) begin
                        ost[lbase+s] <= nb[s*17 +: 11];
                        ocn[lbase+s] <= nb[s*17+11 +: 6];
                    end
                lbase = lbase + LP;
            end
            if (load_e) begin
                for (int s = 0; s < LP; s = s + 1)
                    if (ebase + s < E) begin
                        etg[ebase+s] <= eb[s*10 +: 10];
                        ind0[eb[s*10 +: 10]] = ind0[eb[s*10 +: 10]] + 6'd1;
                    end
                ebase = ebase + LP;
            end

            case (st)
                IDLE: if (start) begin
                    s0r  <= s0;
                    s1r  <= s1;
                    s2r  <= s2;
                    dst_r <= dst;
                    ph   <= 2'd0;
                    a1 <= 64'd0;
                    a2 <= 64'd0;
                    d0 <= 64'd0;
                    b1 <= 64'd0;
                    d1 <= 64'd0;
                    c1 <= 64'd0;
                    d2 <= 64'd0;
                    qh    = 10'd0;
                    qt    = 10'd0;
                    e     = 11'd0;
                    eend  = 11'd0;
                    ic    = 0;
                    st    <= INIT;
                end
                INIT: begin
                    for (int s = 0; s < LP; s = s + 1) begin
                        iidx = ic + s;
                        if (iidx < N) begin
                            w[iidx]   = 64'd0;
                            ind[iidx] = ind0[iidx];
                            if (ind0[iidx] == 6'd0) begin
                                q[qt] = iidx[9:0];
                                qt    = qt + 10'd1;
                            end
                        end
                    end
                    if (ic + LP >= N) begin
                        w[ph == 2'd0 ? s0r : (ph == 2'd1 ? s1r : s2r)] = 64'd1;
                        st <= RUN;
                    end else ic = ic + LP;
                end
                RUN: begin
                    if (qh == qt && e == eend) begin
                        if (ph == 2'd2) st <= FIN;
                        else begin
                            ph <= ph + 2'd1;
                            ic = 0;
                            qh = 10'd0;
                            qt = 10'd0;
                            e  = 11'd0;
                            eend = 11'd0;
                            st <= INIT;
                        end
                    end
                    else if (e == eend) begin
                        u    = q[qh];
                        qh   = qh + 10'd1;
                        wu   <= w[u];
                        e    = ost[u];
                        eend = ost[u] + {5'd0, ocn[u]};
                        if (u == dst_r) begin
                            if (ph == 2'd0) d0 <= w[u];
                            else if (ph == 2'd1) d1 <= w[u];
                            else d2 <= w[u];
                        end
                        if (ph == 2'd0 && u == s1r) a1 <= w[u];
                        if (ph == 2'd0 && u == s2r) a2 <= w[u];
                        if (ph == 2'd1 && u == s2r) b1 <= w[u];
                        if (ph == 2'd2 && u == s1r) c1 <= w[u];
                    end else begin
                        v0  = etg[e];
                        vok = (e + 11'd1 < eend);
                        v1  = vok ? etg[e+1] : v0;
                        if (!vok) begin
                            if (ind[v0] == 6'd1) begin
                                q[qt] = v0; qt = qt + 10'd1;
                            end
                            w[v0]   = w[v0] + wu;
                            ind[v0] = ind[v0] - 6'd1;
                            e       = e + 11'd1;
                        end else if (v0 == v1) begin
                            if (ind[v0] == 6'd2) begin
                                q[qt] = v0; qt = qt + 10'd1;
                            end
                            w[v0]   = w[v0] + (wu << 1);
                            ind[v0] = ind[v0] - 6'd2;
                            e       = e + 11'd2;
                        end else begin
                            if (ind[v0] == 6'd1) begin
                                q[qt] = v0; qt = qt + 10'd1;
                            end
                            if (ind[v1] == 6'd1) begin
                                q[qt] = v1; qt = qt + 10'd1;
                            end
                            w[v0]   = w[v0] + wu;
                            w[v1]   = w[v1] + wu;
                            ind[v0] = ind[v0] - 6'd1;
                            ind[v1] = ind[v1] - 6'd1;
                            e       = e + 11'd2;
                        end
                    end
                end
                FIN: begin
                    answer <= a1*b1*d2 + a2*c1*d1;
                    done   <= 1'b1;
                    st     <= IDLE;
                end
                default: st <= IDLE;
            endcase
        end
    end
endmodule
