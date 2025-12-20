module top (
    input  logic        clk,
    input  logic        rst,
    input  logic [7:0]  char_in, 
    input  logic        valid,   
    input  logic        eol,     
    output logic [31:0] count    
);
    logic [7:0] d;
    logic [7:0] current_val;
    logic [7:0] best;
    logic [7:0] max_right;
    logic       has_seen_first;

    // char -> int
    assign d = char_in - 8'd48;

    // current_val = d*10 + max_right
    assign current_val = (8'(d) << 3) + (8'(d) << 1) + max_right;

    always_ff @(posedge clk) begin
        if (rst) begin
            count          <= 32'd0;
            best           <= 8'd0;
            max_right      <= 8'd0;
            has_seen_first <= 1'b0;
        end else if (valid) begin
            if (has_seen_first) begin
                if (current_val > best) begin
                    best <= current_val;
                end
            end

            if (!has_seen_first || d > max_right) begin
                max_right <= d;
            end
            
            has_seen_first <= 1'b1;
        end else if (eol) begin
            count          <= count + 32'(best);
            best           <= 8'd0;
            max_right      <= 8'd0;
            has_seen_first <= 1'b0;
        end
    end
endmodule
