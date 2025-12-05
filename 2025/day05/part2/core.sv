// Ranges are inserted into a sorted register list one per clock, then merged in a second pass. 
// One comparator array and one shift mux are reused, so the cost is a few hundred comparators
// instead of a full sorting network.
module core #(
    parameter int R = 187  // capacity, must cover the input range count
) (
    input  logic            clk,
    input  logic            rst,
    input  logic            start,
    input  logic [15:0]     n_r,
    input  logic [R*64-1:0] lo,
    input  logic [R*64-1:0] hi,
    output logic [63:0]     total,
    output logic            done
);
    logic [R*64-1:0] slo, shi;
    logic [R*64-1:0] nsl, nsh;
    logic [8:0]      cnt, idx, pos, mi;
    logic [63:0]     clo, chi, acc;
    logic [63:0]     nlo, nhi;
    logic            ins;

    typedef enum logic [1:0] {IDLE, INS, MRG, FIN} st_t;
    st_t st;

    assign ins = (st == INS) && (idx < n_r);

    always_comb begin
        nlo = (idx < R) ? lo[idx*64 +: 64] : 64'd0;
        nhi = (idx < R) ? hi[idx*64 +: 64] : 64'd0;
    end

    // where the new range goes and the shifted list
    always_comb begin
        pos = 9'd0;
        for (int i = 0; i < R; i = i + 1)
            if (i < cnt && slo[i*64 +: 64] < nlo) pos = pos + 9'd1;

        nsl = slo;
        nsh = shi;
        for (int i = 0; i < R; i = i + 1)
            if (i > pos && i <= cnt) begin
                nsl[i*64 +: 64] = slo[(i-1)*64 +: 64];
                nsh[i*64 +: 64] = shi[(i-1)*64 +: 64];
            end
        if (ins) begin
            nsl[pos*64 +: 64] = nlo;
            nsh[pos*64 +: 64] = nhi;
        end
    end

    always_ff @(posedge clk) begin
        if (rst) begin
            st    <= IDLE;
            done  <= 1'b0;
            cnt   <= 9'd0;
            idx   <= 9'd0;
            mi    <= 9'd0;
            acc   <= 64'd0;
            total <= 64'd0;
            slo   <= '0;
            shi   <= '0;
        end else begin
            case (st)
                IDLE: if (start) begin
                    cnt  <= 9'd0;
                    idx  <= 9'd0;
                    mi   <= 9'd0;
                    acc  <= 64'd0;
                    done <= 1'b0;
                    st   <= INS;
                end
                INS: begin
                    if (idx < n_r) begin
                        slo <= nsl;
                        shi <= nsh;
                        cnt <= cnt + 9'd1;
                        idx <= idx + 9'd1;
                    end else begin
                        clo <= slo[0 +: 64];
                        chi <= shi[0 +: 64];
                        mi  <= 9'd1;
                        st  <= MRG;
                    end
                end
                MRG: begin
                    if (mi < cnt) begin
                        if (slo[mi*64 +: 64] <= chi + 64'd1) begin
                            if (shi[mi*64 +: 64] > chi) chi <= shi[mi*64 +: 64];
                        end else begin
                            acc <= acc + (chi - clo) + 64'd1;
                            clo <= slo[mi*64 +: 64];
                            chi <= shi[mi*64 +: 64];
                        end
                        mi <= mi + 9'd1;
                    end else begin
                        total <= acc + ((cnt == 9'd0) ? 64'd0 : (chi - clo) + 64'd1);
                        done  <= 1'b1;
                        st    <= FIN;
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
