// Split each press count into 2q + r: the r = 1 buttons form a subset S
// whose parity matches the target and that does not overshoot it.
// (target - S) / 2 is then the same problem again.
// A stack frame holds one target and expands all of its candidates
// (one parity coset, at most 8) in one cycle.
module core #(
    parameter int M = 10,       // counters
    parameter int K = 13,       // buttons
    parameter int C = 1024,     // parity states
    parameter int NS = 8,       // largest null space
    parameter int SD = 128,     // stack depth
    parameter int BP = 16,      // coset subsets per clock
    parameter int MEMO = 1024   // memo entries
) (
    input  logic          clk,
    input  logic          rst,
    input  logic          load_t,
    input  logic [8:0]    jolt,
    input  logic [3:0]    jidx,
    input  logic          load_b,
    input  logic [M-1:0]  bmask,
    input  logic [3:0]    bidx,
    input  logic          start,
    output logic [31:0]   answer,
    output logic          done
);
    localparam int TW = M*9;
    localparam int INF = 16'hFFFF;

    logic [M-1:0] masks [0:K-1];
    logic [8:0]   tgt   [0:M-1];
    logic [4:0]   mc, kb;

    logic [K-1:0] s0 [0:C-1];
    logic         seen [0:C-1];
    logic [K-1:0] ns [0:NS-1];
    logic [3:0]   nsn;

    logic [13:0]  bs;

    logic [TW-1:0] mtag [0:MEMO-1];
    logic [15:0]   mval [0:MEMO-1];
    logic [15:0]   mgen [0:MEMO-1];
    logic [15:0]   gen;

    logic [TW-1:0] ft   [0:SD-1];
    logic [15:0]   fbest[0:SD-1];
    logic [15:0]   fpc  [0:SD-1];
    logic [3:0]    fpend[0:SD-1];
    logic [6:0]    fpar [0:SD-1];
    logic          fexp [0:SD-1];
    logic [6:0]    sp;

    typedef enum logic [1:0] {IDLE, BUILD, RUN, FIN} st_t;
    st_t st;

    logic [TW-1:0] cur_t, root_t;
    logic [K-1:0]  par_t, s0v;
    logic [4:0]    cur_d;
    logic [9:0]    hcur, hch;
    logic          memhit;

    logic [K-1:0]  cs [0:NS-1];       // candidate subsets
    logic [15:0]   cpco [0:NS-1];     // their press counts
    logic [TW-1:0] ct [0:NS-1];       // their child targets
    logic          cok [0:NS-1];
    logic          cz [0:NS-1];
    logic [15:0]   bestc;
    logic [3:0]    pushn;
    logic [8:0]    cnti;
    logic [13:0]   bs_l;
    logic [K-1:0]  pl;
    logic [6:0]    kp;
    logic [TW-1:0] ctb;
    logic          okb;

    always_comb begin
        root_t = '0;
        for (int i = 0; i < M; i = i + 1)
            root_t[i*9 +: 9] = (i < mc) ? tgt[i] : 9'd0;
    end

    always_comb begin
        cur_t = ft[sp];
        par_t = '0;
        for (int i = 0; i < M; i = i + 1)
            par_t[i] = (i < mc) ? cur_t[i*9] : 1'b0;
        cur_d = seen[par_t] ? nsn : 5'd0;
        s0v   = s0[par_t];
    end

    always_comb begin
        hcur = '0;
        for (int i = 0; i < TW/10; i = i + 1)
            hcur = hcur ^ cur_t[i*10 +: 10];
        memhit = (mgen[hcur] == gen) && (mtag[hcur] == cur_t);
    end

    // candidate set of the current frame, all evaluated in parallel
    always_comb begin
        bestc = INF;
        pushn = 4'd0;
        for (int i = 0; i < NS; i = i + 1) begin
            cs[i]   = s0v ^ ns[i];
            cpco[i] = 16'd0;
            ct[i]   = '0;
            cok[i]  = 1'b0;
            cz[i]   = 1'b0;
            if (i < cur_d) begin
                okb = 1'b1;
                ctb = '0;
                for (int j = 0; j < M; j = j + 1) begin
                    cnti = 9'd0;
                    for (int q = 0; q < K; q = q + 1)
                        if (cs[i][q] && masks[q][j]) cnti = cnti + 9'd1;
                    ctb[j*9 +: 9] = (cur_t[j*9 +: 9] - cnti) >> 1;
                    if (j < mc && cnti > cur_t[j*9 +: 9]) okb = 1'b0;
                end
                cok[i] = okb;
                ct[i]  = ctb;
                for (int j = 0; j < K; j = j + 1)
                    if (cs[i][j]) cpco[i] = cpco[i] + 16'd1;
                cz[i] = (ctb == '0);
                if (okb && ctb == '0 && cpco[i] < bestc) bestc = cpco[i];
                if (okb && ctb != '0) pushn = pushn + 4'd1;
            end
        end
    end

    always_ff @(posedge clk) begin
        if (rst) begin
            st   <= IDLE;
            done <= 1'b0;
            nsn  = 4'd0;
            sp   = 7'd0;
            kb   <= 5'd0;
            gen  <= 16'd0;
            for (int c = 0; c < C; c = c + 1) seen[c] = 1'b0;
        end else begin
            if (load_t) tgt[jidx] <= jolt;
            if (load_t) mc <= jidx + 4'd1;
            if (load_b) masks[bidx] <= bmask;
            if (load_b) kb <= bidx + 4'd1;

            case (st)
                IDLE: if (start) begin
                    bs   <= '0;
                    nsn  = 4'd0;
                    done <= 1'b0;
                    gen  <= gen + 16'd1;
                    for (int c = 0; c < C; c = c + 1) seen[c] = 1'b0;
                    st   <= BUILD;
                end
                BUILD: begin
                    for (int l = 0; l < BP; l = l + 1) begin
                        bs_l = bs + l;
                        if (bs_l < (14'd1 << kb)) begin
                            pl = '0;
                            for (int q = 0; q < K; q = q + 1)
                                if (bs_l[q]) pl = pl ^ masks[q];
                            if (!seen[pl]) begin
                                seen[pl] = 1'b1;
                                s0[pl]   = bs_l;
                            end
                            if (pl == '0 && nsn < NS) begin
                                ns[nsn] = bs_l;
                                nsn     = nsn + 4'd1;
                            end
                        end
                    end
                    if (bs + 14'(BP) >= (14'd1 << kb)) begin
                        ft[0]   = root_t;
                        fbest[0] = INF;
                        fpc[0]  = 16'd0;
                        fpend[0] = 4'd0;
                        fpar[0] = 7'd0;
                        fexp[0] = 1'b0;
                        sp      = 7'd0;
                        st      <= RUN;
                    end else
                        bs <= bs + 14'(BP);
                end
                RUN: begin
                    if (!fexp[sp]) begin
                        if (memhit) begin
                            // known target: return straight away
                            if (sp == 0) begin
                                answer <= (mval[hcur] == INF) ? 32'd0 : 32'(mval[hcur]);
                                done   <= 1'b1;
                                st     <= IDLE;
                            end else begin
                                if (mval[hcur] != INF &&
                                    fpc[sp] + (mval[hcur] << 1) < fbest[fpar[sp]])
                                    fbest[fpar[sp]] = fpc[sp] + (mval[hcur] << 1);
                                fpend[fpar[sp]] = fpend[fpar[sp]] - 4'd1;
                                sp = sp - 7'd1;
                            end
                        end else if (pushn == 4'd0) begin
                            // leaf: every candidate lands on zero or overshoots
                            if (sp == 0) begin
                                answer <= (bestc == INF) ? 32'd0 : 32'(bestc);
                                done   <= 1'b1;
                                st     <= IDLE;
                            end else begin
                                if (bestc != INF &&
                                    fpc[sp] + (bestc << 1) < fbest[fpar[sp]])
                                    fbest[fpar[sp]] = fpc[sp] + (bestc << 1);
                                fpend[fpar[sp]] = fpend[fpar[sp]] - 4'd1;
                                sp = sp - 7'd1;
                            end
                            mtag[hcur] <= cur_t;
                            mval[hcur] <= bestc;
                            mgen[hcur] <= gen;
                        end else begin
                            kp = sp;
                            for (int i = 0; i < NS; i = i + 1)
                                if (i < cur_d && cok[i] && !cz[i]) begin
                                    kp = kp + 7'd1;
                                    ft[kp]    = ct[i];
                                    fbest[kp] = INF;
                                    fpc[kp]   = cpco[i];
                                    fpend[kp] = 4'd0;
                                    fpar[kp]  = sp;
                                    fexp[kp]  = 1'b0;
                                end
                            fbest[sp] = bestc;
                            fpend[sp] = pushn;
                            fexp[sp]  = 1'b1;
                            sp = kp;
                        end
                    end else begin
                        // all children have returned
                        mtag[hcur] <= cur_t;
                        mval[hcur] <= fbest[sp];
                        mgen[hcur] <= gen;
                        if (sp == 0) begin
                            answer <= (fbest[0] == INF) ? 32'd0 : 32'(fbest[0]);
                            done   <= 1'b1;
                            st     <= IDLE;
                        end else begin
                            if (fbest[sp] != INF &&
                                fpc[sp] + (fbest[sp] << 1) < fbest[fpar[sp]])
                                fbest[fpar[sp]] = fpc[sp] + (fbest[sp] << 1);
                            fpend[fpar[sp]] = fpend[fpar[sp]] - 4'd1;
                            sp = sp - 7'd1;
                        end
                    end
                end
                FIN: begin
                    done <= 1'b1;
                    st   <= IDLE;
                end
                default: st <= IDLE;
            endcase
        end
    end
endmodule
