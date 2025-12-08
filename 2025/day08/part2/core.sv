module core #(
    parameter int N = 1000,
    parameter int L = 8
) (
    input  logic            clk,
    input  logic            rst,
    input  logic            load,
    input  logic [L*17-1:0] x,
    input  logic [L*17-1:0] y,
    input  logic [L*17-1:0] z,
    input  logic            start,
    output logic [63:0] answer,
    output logic        done
);
    logic [16:0] xs    [0:N-1];
    logic [16:0] ys    [0:N-1];
    logic [16:0] zs    [0:N-1];
    logic [37:0] mdist [0:N-1];
    logic [9:0]  par   [0:N-1];
    logic        used  [0:N-1];

    typedef enum logic [1:0] {IDLE, INIT, RUN, FIN} st_t;
    st_t st;

    integer li;
    integer step;

    logic [37:0] best;
    integer      bi;

    logic [16:0] ux, uy, uz;
    logic signed [17:0] dxs, dys, dzs;
    logic [37:0]        d2s;

    // closest node that is not in the tree yet
    always_comb begin
        best = {38{1'b1}};
        bi   = 0;
        for (int n = 0; n < N; n = n + 1)
            if (!used[n] && mdist[n] < best) begin
                best = mdist[n];
                bi   = n;
            end
    end

    // coordinates of the node being added
    always_comb begin
        ux = xs[bi];
        uy = ys[bi];
        uz = zs[bi];
    end

    always_ff @(posedge clk) begin
        if (rst) begin
            st   <= IDLE;
            li   <= 0;
            done <= 1'b0;
            for (int n = 0; n < N; n = n + 1) begin
                used[n]  = 1'b0;
                mdist[n] = {38{1'b1}};
                par[n]   = 10'd0;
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
                    used[0] <= 1'b1;
                    step    <= 1;
                    st      <= INIT;
                end
                INIT: begin
                    // seed every distance from node 0
                    for (int n = 0; n < N; n = n + 1) begin
                        dxs = $signed({1'b0, xs[0]}) - $signed({1'b0, xs[n]});
                        dys = $signed({1'b0, ys[0]}) - $signed({1'b0, ys[n]});
                        dzs = $signed({1'b0, zs[0]}) - $signed({1'b0, zs[n]});
                        d2s = dxs*dxs + dys*dys + dzs*dzs;
                        if (!used[n] && d2s < mdist[n]) begin
                            mdist[n] = d2s;
                            par[n]   = 10'd0;
                        end
                    end
                    st <= RUN;
                end
                RUN: begin
                    answer  <= xs[bi] * xs[par[bi]];
                    used[bi] <= 1'b1;
                    for (int n = 0; n < N; n = n + 1) begin
                        // nodes already in the tree keep zero inputs, so their
                        // multipliers stop switching
                        dxs = used[n] ? 18'sd0 : ($signed({1'b0, ux}) - $signed({1'b0, xs[n]}));
                        dys = used[n] ? 18'sd0 : ($signed({1'b0, uy}) - $signed({1'b0, ys[n]}));
                        dzs = used[n] ? 18'sd0 : ($signed({1'b0, uz}) - $signed({1'b0, zs[n]}));
                        d2s = dxs*dxs + dys*dys + dzs*dzs;
                        if (!used[n] && d2s < mdist[n]) begin
                            mdist[n] = d2s;
                            par[n]   = bi[9:0];
                        end
                    end
                    if (step == N-1) st <= FIN;
                    else step <= step + 1;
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
