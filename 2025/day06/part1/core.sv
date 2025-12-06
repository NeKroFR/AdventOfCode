module core #(
    parameter int ROWS   = 4,  // number rows in the worksheet
    parameter int DIGITS = 4,  // widest number, in digits
    parameter int LANES  = 8   // columns consumed per clock
) (
    input  logic                    clk,
    input  logic                    rst,
    input  logic                    valid,
    input  logic [ROWS*LANES*4-1:0] dig,    // digit (c*ROWS + r)*4 +: 4
    input  logic [ROWS*LANES-1:0]   isdig,  // bit c*ROWS + r
    input  logic [LANES*2-1:0]      op,     // 2 bits per column
    output logic [63:0]             total
);
    localparam int AW = DIGITS * 4;  // room for DIGITS decimal digits

    logic [ROWS*AW-1:0] acc;   // digits seen so far, per row
    logic [ROWS-1:0]    seen;  // this row had a number in the problem
    logic [1:0]         op_r;
    logic               have;  // a problem is being read
    logic [63:0]        total_r;

    logic [ROWS*AW-1:0] acc_n;
    logic [ROWS-1:0]    seen_n;
    logic [1:0]         op_n;
    logic               have_n;
    logic [63:0]        total_n;

    // Walk the LANES columns of the chunk in order, carrying the state
    always_comb begin
        logic [ROWS*AW-1:0] a;
        logic [ROWS-1:0]    sn;
        logic [1:0]         opr;
        logic               hv, sep;
        logic [63:0]        tv, sm, ps;
        logic [AW-1:0]      n, f;

        a   = acc;
        sn  = seen;
        opr = op_r;
        hv  = have;
        tv  = total_r;
        sm  = 64'd0;
        ps  = 64'd1;
        n   = '0;
        f   = {{(AW-1){1'b0}}, 1'b1};
        sep = 1'b0;

        for (int c = 0; c < LANES; c = c + 1) begin
            // separator: every row blank and no operator
            sep = (isdig[c*ROWS +: ROWS] == '0) && (op[c*2 +: 2] == 2'd0);
            if (sep) begin
                if (hv) begin
                    sm = 64'd0;
                    ps = 64'd1;
                    for (int r = 0; r < ROWS; r = r + 1) begin
                        n = sn[r] ? a[r*AW +: AW] : '0;
                        f = sn[r] ? n : {{(AW-1){1'b0}}, 1'b1};
                        sm = sm + 64'(n);
                        ps = ps * f;
                    end
                    tv = tv + ((opr == 2'd2) ? ps : sm);
                end
                a   = '0;
                sn  = '0;
                opr = 2'd0;
                hv  = 1'b0;
            end else begin
                if (op[c*2 +: 2] != 2'd0) opr = op[c*2 +: 2];
                for (int r = 0; r < ROWS; r = r + 1)
                    if (isdig[c*ROWS + r]) begin
                        a[r*AW +: AW] = a[r*AW +: AW] * 4'd10 + dig[(c*ROWS + r)*4 +: 4];
                        sn[r] = 1'b1;
                    end
                hv = 1'b1;
            end
        end

        acc_n   = a;
        seen_n  = sn;
        op_n    = opr;
        have_n  = hv;
        total_n = tv;
    end

    always_ff @(posedge clk) begin
        if (rst) begin
            acc     <= '0;
            seen    <= '0;
            op_r    <= 2'd0;
            have    <= 1'b0;
            total_r <= 64'd0;
        end else if (valid) begin
            acc     <= acc_n;
            seen    <= seen_n;
            op_r    <= op_n;
            have    <= have_n;
            total_r <= total_n;
        end
    end

    assign total = total_r;
endmodule
