module core #(
    parameter int N = 1000,  // junction boxes
    parameter int K = 1000,  // pairs to connect
    parameter int P = 128,   // pairs evaluated per clock
    parameter int L = 8      // points loaded per clock
) (
    input  logic          clk,
    input  logic          rst,
    input  logic          load,
    input  logic [L*17-1:0] x,
    input  logic [L*17-1:0] y,
    input  logic [L*17-1:0] z,
    input  logic          start,
    output logic [63:0]   answer,
    output logic          done
);
    localparam int KW = 58;  // {d2[37:0], i[9:0], j[9:0]}

    logic [16:0] xs [0:N-1];
    logic [16:0] ys [0:N-1];
    logic [16:0] zs [0:N-1];

    logic [KW-1:0] keep [0:K-1];

    logic [9:0]  comp [0:N-1];
    logic [16:0] sz   [0:N-1];

    typedef enum logic [2:0] {IDLE, SCAN, UNION, TOP, FIN} st_t;
    st_t st;

    integer li;
    integer ii, jj;
    logic [16:0] xi, yi, zi;

    logic signed [17:0] dxs, dys, dzs;

    logic [KW-1:0] maxv, maxv2;
    integer       maxi, maxi2;
    integer       fill;
    logic [KW-1:0] lastk;        // last key taken from the current chunk
    logic [KW-1:0] pick, pick2;  // two smallest qualifying keys of the chunk
    logic          pok, pok2;
    logic [7:0]    qcnt;  // how many keys in the chunk qualify

    integer      uk;
    integer      tk;
    logic [9:0]  ei, ej, ca, cb;
    logic [16:0] s1, s2, s3;
    integer      i1, i2;
    logic [16:0] tm;
    integer      tmi;

    // two largest keys in the buffer and where they live
    always_comb begin
        logic [KW-1:0] m1, m2;
        integer        j1, j2;
        m1 = '0;
        m2 = '0;
        j1 = 0;
        j2 = 0;
        for (int k = 0; k < K; k = k + 1)
            if (keep[k] > m1) begin
                m2 = m1; j2 = j1;
                m1 = keep[k]; j1 = k;
            end else if (keep[k] > m2) begin
                m2 = keep[k]; j2 = k;
            end
        maxv  = m1;
        maxi  = j1;
        maxv2 = m2;
        maxi2 = j2;
    end

    // row head of the pair being scanned
    always_comb begin
        xi = xs[ii];
        yi = ys[ii];
        zi = zs[ii];
    end

    // smallest key in the chunk above lastk that belongs in the buffer
    always_comb begin
        logic [KW-1:0] k, best, best2;
        logic [P-1:0]  sel;
        logic [37:0]   dd;
        integer        idx;
        best  = {KW{1'b1}};
        best2 = {KW{1'b1}};
        sel   = '0;
        qcnt  = 0;
        dxs   = '0;
        dys   = '0;
        dzs   = '0;
        dd    = '0;
        for (int s = 0; s < P; s = s + 1) begin
            idx = jj + s;
            if (idx <= N-1) begin
                dxs = $signed({1'b0, xi}) - $signed({1'b0, xs[idx]});
                dys = $signed({1'b0, yi}) - $signed({1'b0, ys[idx]});
                dzs = $signed({1'b0, zi}) - $signed({1'b0, zs[idx]});
                dd  = dxs*dxs + dys*dys + dzs*dzs;
                k   = {dd, ii[9:0], idx[9:0]};
            end else begin
                k = {KW{1'b1}};
            end
            if (k > lastk && ((fill < K) ? (idx <= N-1) : (k < maxv))) begin
                qcnt = qcnt + 1;
                if (k < best) begin
                    best2 = best;
                    best  = k;
                    sel   = '0;
                    sel[s] = 1'b1;
                end else if (k < best2) begin
                    best2 = k;
                end
            end
        end
        pick  = best;
        pok   = |sel;
        pick2 = best2;
        pok2  = (best2 != {KW{1'b1}});
    end

    // endpoints and component labels of the edge being unioned
    always_comb begin
        ei = keep[uk][19:10];
        ej = keep[uk][9:0];
        ca = comp[ei];
        cb = comp[ej];
    end

    always_ff @(posedge clk) begin
        if (rst) begin
            st   <= IDLE;
            li   <= 0;
            done <= 1'b0;
            for (int k = 0; k < K; k = k + 1) keep[k] = '0;
            for (int n = 0; n < N; n = n + 1) begin
                comp[n] = n[9:0];
                sz[n]   = 17'd1;
            end
        end else begin
            if (load) begin
                for (int s = 0; s < L; s = s + 1)
                    if (li + s < N) begin
                        xs[li+s] <= x[s*17 +: 17];
                        ys[li+s] <= y[s*17 +: 17];
                        zs[li+s] <= z[s*17 +: 17];
                    end
                li <= li + L;
            end

            case (st)
                IDLE: if (start) begin
                    fill  <= 0;
                    ii    <= 0;
                    jj    <= 1;
                    uk    <= 0;
                    lastk <= '0;
                    st    <= SCAN;
                end
                SCAN: begin
                    if (pok) begin
                        if (fill < K) begin
                            keep[fill] <= pick;
                            fill       <= fill + 1;
                        end else begin
                            keep[maxi] <= pick;
                        end
                        lastk <= pick;
                    end
                    if (pok && pok2 && ((fill + 1 < K) ||
                                        (fill >= K && pick2 < maxv2))) begin
                        if (fill + 1 < K) begin
                            keep[fill+1] <= pick2;
                            fill         <= fill + 2;
                        end else begin
                            keep[maxi2] <= pick2;
                        end
                        lastk <= pick2;
                    end
                    if (!pok || qcnt <= ((pok && pok2 &&
                        ((fill + 1 < K) || (fill >= K && pick2 < maxv2))) ? 2 : 1)) begin
                        lastk <= '0;
                        if (jj + P >= N) begin
                            if (ii == N-2) st <= UNION;
                            else begin
                                ii <= ii + 1;
                                jj <= ii + 2;
                            end
                        end else jj <= jj + P;
                    end
                end
                UNION: begin
                    if (ca != cb) begin
                        for (int n = 0; n < N; n = n + 1)
                            if (comp[n] == cb) comp[n] = ca;
                        sz[ca] <= sz[ca] + sz[cb];
                        sz[cb] <= 17'd0;
                    end
                    if (uk == K-1) st <= TOP;
                    else uk <= uk + 1;
                end
                TOP: begin
                    tm  = 17'd0;
                    tmi = 0;
                    if (tk == 0) begin
                        for (int n = 0; n < N; n = n + 1)
                            if (sz[n] > tm) begin tm = sz[n]; tmi = n; end
                        s1 <= tm;
                        i1 <= tmi;
                    end else if (tk == 1) begin
                        for (int n = 0; n < N; n = n + 1)
                            if (n != i1 && sz[n] > tm) begin tm = sz[n]; tmi = n; end
                        s2 <= tm;
                        i2 <= tmi;
                    end else begin
                        for (int n = 0; n < N; n = n + 1)
                            if (n != i1 && n != i2 && sz[n] > tm) tm = sz[n];
                        s3 <= tm;
                        st <= FIN;
                    end
                    tk <= tk + 1;
                end
                FIN: begin
                    answer <= s1 * s2 * s3;
                    done   <= 1'b1;
                    st     <= IDLE;
                end
                default: st <= IDLE;
            endcase
        end
    end
endmodule
