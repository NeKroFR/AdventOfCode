module core #(
    parameter int L = 8,        // regions per clock
    parameter int K = 6         // shapes
) (
    input  logic            clk,
    input  logic            rst,
    input  logic            load_s,
    input  logic [K*4-1:0]  sarea,
    input  logic            load_r,
    input  logic [L-1:0]    rvalid,
    input  logic [L*54-1:0] rdata,
    input  logic            start,
    output logic [31:0]     answer,
    output logic            done
);
    logic [3:0]  area [0:K-1];
    logic [31:0] fits;
    logic [31:0] cfits;

    typedef enum logic [1:0] {IDLE, RUN, FIN} st_t;
    st_t st;

    // one region per lane: width, height and one count per shape
    always_comb begin
        logic [13:0] need, have;
        cfits = 32'd0;
        for (int s = 0; s < L; s = s + 1) begin
            need = 14'd0;
            for (int i = 0; i < K; i = i + 1)
                need = need + 14'(rdata[s*54+12+i*7 +: 7]) * 14'(area[i]);
            have = 14'(rdata[s*54 +: 6]) * 14'(rdata[s*54+6 +: 6]);
            if (rvalid[s] && need <= have) cfits = cfits + 32'd1;
        end
    end

    always_ff @(posedge clk) begin
        if (rst) begin
            st   <= IDLE;
            done <= 1'b0;
            fits <= 32'd0;
        end else begin
            if (load_s)
                for (int i = 0; i < K; i = i + 1)
                    area[i] <= sarea[i*4 +: 4];

            case (st)
                IDLE: if (start) begin
                    fits <= 32'd0;
                    done <= 1'b0;
                    st   <= RUN;
                end
                RUN: begin
                    if (load_r) fits <= fits + cfits;
                    else        st   <= FIN;
                end
                FIN: begin
                    answer <= fits;
                    done   <= 1'b1;
                    st     <= IDLE;
                end
                default: st <= IDLE;
            endcase
        end
    end
endmodule
