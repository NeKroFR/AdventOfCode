// Counts paths from one device to another.
// Kahn's topological sweep doubles as the DP:
// when a node leaves the queue its path count is final,
// so it can be pushed to its successors right away.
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
    input  logic [9:0]       src,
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
    logic [9:0]  src_r, dst_r;
    logic [9:0]  u, v0, v1;
    logic [10:0] e, eend;
    logic [63:0] wu, wdst;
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
                    src_r <= src;
                    dst_r <= dst;
                    qh    = 10'd0;
                    qt    = 10'd0;
                    e     = 11'd0;
                    eend  = 11'd0;
                    ic    = 0;
                    wdst  <= 64'd0;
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
                        w[src_r] = 64'd1;
                        st       <= RUN;
                    end else ic = ic + LP;
                end
                RUN: begin
                    if (qh == qt && e == eend) st <= FIN;
                    else if (e == eend) begin
                        u    = q[qh];
                        qh   = qh + 10'd1;
                        wu   <= w[u];
                        e    = ost[u];
                        eend = ost[u] + {5'd0, ocn[u]};
                        if (u == dst_r) wdst <= w[u];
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
                    answer <= wdst;
                    done   <= 1'b1;
                    st     <= IDLE;
                end
                default: st <= IDLE;
            endcase
        end
    end
endmodule
