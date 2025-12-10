module core #(
    parameter int M = 10,  // indicator lights
    parameter int K = 13,  // buttons
    parameter int P = 64   // subsets per clock
) (
    input  logic          clk,
    input  logic          rst,
    input  logic          load,  // machine header
    input  logic [M-1:0]  lights,
    input  logic [4:0]    nbtn,
    input  logic          load_b,  // one button
    input  logic [M-1:0]  bmask,
    input  logic [3:0]    bidx,
    input  logic          start,
    output logic [31:0]   answer,
    output logic          done
);
    logic [M-1:0] masks [0:K-1];
    logic [M-1:0] target;
    logic [4:0]   kb;
    logic [13:0]  s;  // subset base
    logic [31:0]  best;
    logic [31:0]  cmax;

    typedef enum logic [1:0] {IDLE, RUN, FIN} st_t;
    st_t st;

    // best matching subset in this chunk of P
    always_comb begin
        logic [M-1:0] v;
        logic [31:0]  cost;
        logic [13:0]  idx;
        cmax = 32'hFFFF_FFFF;
        for (int l = 0; l < P; l = l + 1) begin
            idx  = s + l[13:0];
            v    = '0;
            cost = '0;
            for (int j = 0; j < K; j = j + 1) begin
                if (idx[j]) v = v ^ masks[j];
                if (idx[j]) cost = cost + 32'd1;
            end
            if (idx < (14'd1 << kb) && v == target && cost < cmax)
                cmax = cost;
        end
    end

    always_ff @(posedge clk) begin
        if (rst) begin
            st   <= IDLE;
            done <= 1'b0;
            best <= 32'hFFFF_FFFF;
            for (int j = 0; j < K; j = j + 1) masks[j] = '0;
        end else begin
            if (load) begin
                target <= lights;
                kb     <= nbtn;
            end
            if (load_b) masks[bidx] <= bmask;

            case (st)
                IDLE: if (start) begin
                    best <= 32'hFFFF_FFFF;
                    s    <= '0;
                    done <= 1'b0;
                    st   <= RUN;
                end
                RUN: begin
                    if (cmax < best) best <= cmax;
                    if (s + P >= (14'd1 << kb)) st <= FIN;
                    else s <= s + P;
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
