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

    logic [63:0] sum_r;   // running sum of the problem's numbers
    logic [63:0] prod_r;  // running product of the problem's numbers
    logic [1:0]  op_r;
    logic        have;  // a problem is being read
    logic [63:0] total_r;

    logic [63:0] sum_n, prod_n, total_n;
    logic [1:0]  op_n;
    logic        have_n;

    // Walk the LANES columns of the chunk in order, carrying the state
    always_comb begin
        logic [63:0]   sr, pr, tv;
        logic [1:0]    opr;
        logic          hv, sep;
        logic [AW-1:0] v;

        sr  = sum_r;
        pr  = prod_r;
        opr = op_r;
        hv  = have;
        tv  = total_r;
        v   = '0;
        sep = 1'b0;

        for (int c = 0; c < LANES; c = c + 1) begin
            // separator: every row blank and no operator
            sep = (isdig[c*ROWS +: ROWS] == '0) && (op[c*2 +: 2] == 2'd0);
            if (sep) begin
                if (hv) tv = tv + ((opr == 2'd2) ? pr : sr);
                sr  = 64'd0;
                pr  = 64'd1;
                opr = 2'd0;
                hv  = 1'b0;
            end else begin
                if (op[c*2 +: 2] != 2'd0) opr = op[c*2 +: 2];
                // cephalopod number: digits of this column, top to bottom
                v = '0;
                for (int r = 0; r < ROWS; r = r + 1)
                    if (isdig[c*ROWS + r])
                        v = v * 4'd10 + dig[(c*ROWS + r)*4 +: 4];
                if (isdig[c*ROWS +: ROWS] != '0) begin
                    if (hv) begin
                        sr = sr + 64'(v);
                        pr = pr * v;
                    end else begin
                        sr = 64'(v);
                        pr = 64'(v);
                    end
                end
                hv = 1'b1;
            end
        end

        sum_n   = sr;
        prod_n  = pr;
        op_n    = opr;
        have_n  = hv;
        total_n = tv;
    end

    always_ff @(posedge clk) begin
        if (rst) begin
            sum_r   <= 64'd0;
            prod_r  <= 64'd1;
            op_r    <= 2'd0;
            have    <= 1'b0;
            total_r <= 64'd0;
        end else if (valid) begin
            sum_r   <= sum_n;
            prod_r  <= prod_n;
            op_r    <= op_n;
            have    <= have_n;
            total_r <= total_n;
        end
    end

    assign total = total_r;
endmodule
