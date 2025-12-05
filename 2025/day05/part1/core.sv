// LANES IDs are tested per clock against all n_r ranges in parallel
module core #(
    parameter int R     = 187,  // capacity, must cover the input range count
    parameter int LANES = 32    // available IDs per clock
) (
    input  logic                clk,
    input  logic                rst,
    input  logic                valid,
    input  logic [15:0]         n_r,
    input  logic [R*64-1:0]     lo,     // packed: range r = lo[r*64 +: 64]
    input  logic [R*64-1:0]     hi,
    input  logic [LANES*64-1:0] id,     // packed: lane i = id[i*64 +: 64]
    input  logic [LANES-1:0]    mask,   // 1 = this lane holds a real ID
    output logic [31:0]         count
);
    logic [31:0] add;

    always_comb begin
        logic [63:0] x;
        logic        hit;
        add = 32'd0;
        for (int i = 0; i < LANES; i = i + 1) begin
            x   = 64'd0;
            hit = 1'b0;
            if (mask[i]) begin
                x = id[i*64 +: 64];
                for (int r = 0; r < R; r = r + 1)
                    if (r < n_r && lo[r*64 +: 64] <= x && x <= hi[r*64 +: 64])
                        hit = 1'b1;
                if (hit) add = add + 32'd1;
            end
        end
    end

    always_ff @(posedge clk) begin
        if (rst) count <= 32'd0;
        else if (valid) count <= count + add;
    end
endmodule
